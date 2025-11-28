"""
Redis Streams Manager
Drop-in replacement for Kafka streaming - much lighter weight for Pi5
Uses Redis Streams for pub/sub messaging with consumer groups
"""
import json
import asyncio
from typing import Dict, Any, Optional, Callable, List
from dataclasses import dataclass
from datetime import datetime
import logging
import redis.asyncio as redis
from redis.exceptions import ResponseError

logger = logging.getLogger(__name__)


@dataclass
class StreamMessage:
    """Message for streaming - compatible with KafkaManager.StreamMessage"""
    topic: str
    key: str
    value: Dict[str, Any]
    timestamp: datetime
    source: str
    metadata: Dict[str, Any]


class RedisStreamsManager:
    """
    Redis Streams manager - drop-in replacement for KafkaManager.

    Benefits over Kafka:
    - Much lower memory footprint (~50MB vs ~500MB+)
    - No Zookeeper dependency
    - Simpler architecture
    - Already have Redis running for caching

    Topics (streams):
    - edge.telemetry: System telemetry from edge devices
    - edge.ai.inference: AI inference results from edge
    - edge.sensors: Sensor data from edge devices
    - cloud.commands: Commands from cloud to edge
    - analytics.events: Processed analytics events
    - analytics.api_events: API request metrics
    """

    def __init__(
        self,
        redis_url: str = "redis://localhost:6379",
        password: Optional[str] = None,
        client_id: str = "prime-spark-ai",
        max_stream_length: int = 10000  # Trim streams to prevent unbounded growth
    ):
        self.redis_url = redis_url
        self.password = password
        self.client_id = client_id
        self.max_stream_length = max_stream_length
        self._redis: Optional[redis.Redis] = None
        self._consumers: Dict[str, asyncio.Task] = {}
        self._running = False

    async def _get_redis(self) -> redis.Redis:
        """Get or create Redis connection"""
        if self._redis is None:
            self._redis = redis.from_url(
                self.redis_url,
                password=self.password,
                decode_responses=True
            )
        return self._redis

    async def create_topics(self, topics: List[str], **kwargs):
        """
        Create streams (topics) - Redis auto-creates on first write,
        but we can pre-create consumer groups.
        """
        r = await self._get_redis()

        for topic in topics:
            try:
                # Create stream with initial placeholder if it doesn't exist
                # This ensures consumer groups can be created
                await r.xadd(
                    topic,
                    {"_init": "stream_created"},
                    maxlen=self.max_stream_length
                )
                logger.info(f"Initialized stream: {topic}")
            except Exception as e:
                logger.debug(f"Stream {topic} may already exist: {e}")

    async def create_consumer_group(
        self,
        topic: str,
        group_id: str,
        start_from: str = "$"  # $ = new messages only, 0 = from beginning
    ):
        """Create a consumer group for a stream"""
        r = await self._get_redis()

        try:
            await r.xgroup_create(
                name=topic,
                groupname=group_id,
                id=start_from,
                mkstream=True
            )
            logger.info(f"Created consumer group {group_id} for stream {topic}")
        except ResponseError as e:
            if "BUSYGROUP" in str(e):
                logger.debug(f"Consumer group {group_id} already exists for {topic}")
            else:
                raise

    async def send_message(
        self,
        topic: str,
        message: Dict[str, Any],
        key: Optional[str] = None,
        source: str = "edge"
    ) -> bool:
        """
        Send message to Redis stream.

        Args:
            topic: Stream name (e.g., "edge.telemetry")
            message: Message payload
            key: Message key (stored as field)
            source: Source identifier (edge/cloud)

        Returns:
            Success boolean
        """
        try:
            r = await self._get_redis()

            # Wrap message with metadata (same format as Kafka)
            wrapped_message = {
                "timestamp": datetime.utcnow().isoformat(),
                "source": source,
                "key": key or "",
                "data": json.dumps(message)  # JSON-encode nested dict
            }

            # Add to stream with auto-trimming
            message_id = await r.xadd(
                topic,
                wrapped_message,
                maxlen=self.max_stream_length
            )

            logger.debug(f"Sent message to {topic}: {message_id}")
            return True

        except Exception as e:
            logger.error(f"Failed to send message to {topic}: {e}")
            return False

    async def subscribe_consumer(
        self,
        topics: List[str],
        group_id: str,
        callback: Callable[[StreamMessage], None],
        consumer_name: Optional[str] = None,
        batch_size: int = 10,
        block_ms: int = 1000
    ):
        """
        Subscribe to Redis streams with a callback (consumer group pattern).

        Args:
            topics: List of streams to subscribe to
            group_id: Consumer group ID
            callback: Function to call for each message
            consumer_name: Name of this consumer in the group
            batch_size: Number of messages to fetch per read
            block_ms: How long to block waiting for messages
        """
        consumer_name = consumer_name or f"{self.client_id}-{group_id}"
        r = await self._get_redis()

        # Create consumer groups for each topic
        for topic in topics:
            await self.create_consumer_group(topic, group_id)

        self._running = True

        async def consume():
            streams = {topic: ">" for topic in topics}  # ">" means new messages only

            while self._running:
                try:
                    # Read from all streams in the group
                    results = await r.xreadgroup(
                        groupname=group_id,
                        consumername=consumer_name,
                        streams=streams,
                        count=batch_size,
                        block=block_ms
                    )

                    if not results:
                        continue

                    for stream_name, messages in results:
                        for message_id, fields in messages:
                            try:
                                # Parse the message
                                data = json.loads(fields.get("data", "{}"))
                                timestamp_str = fields.get("timestamp", datetime.utcnow().isoformat())

                                stream_msg = StreamMessage(
                                    topic=stream_name,
                                    key=fields.get("key", ""),
                                    value=data,
                                    timestamp=datetime.fromisoformat(timestamp_str),
                                    source=fields.get("source", "unknown"),
                                    metadata={"message_id": message_id}
                                )

                                # Call callback (run in executor if it's blocking)
                                if asyncio.iscoroutinefunction(callback):
                                    await callback(stream_msg)
                                else:
                                    loop = asyncio.get_event_loop()
                                    await loop.run_in_executor(None, callback, stream_msg)

                                # Acknowledge message
                                await r.xack(stream_name, group_id, message_id)

                            except Exception as e:
                                logger.error(f"Error processing message {message_id}: {e}")

                except asyncio.CancelledError:
                    break
                except Exception as e:
                    logger.error(f"Consumer error: {e}")
                    await asyncio.sleep(1)  # Back off on error

        # Start consumer task
        task = asyncio.create_task(consume())
        self._consumers[group_id] = task

        return task

    async def read_stream(
        self,
        topic: str,
        count: int = 100,
        start_id: str = "-",
        end_id: str = "+"
    ) -> List[StreamMessage]:
        """
        Read messages from a stream without consumer groups.
        Useful for one-time reads or debugging.
        """
        r = await self._get_redis()

        messages = await r.xrange(topic, min=start_id, max=end_id, count=count)

        result = []
        for message_id, fields in messages:
            try:
                data = json.loads(fields.get("data", "{}"))
                timestamp_str = fields.get("timestamp", datetime.utcnow().isoformat())

                result.append(StreamMessage(
                    topic=topic,
                    key=fields.get("key", ""),
                    value=data,
                    timestamp=datetime.fromisoformat(timestamp_str),
                    source=fields.get("source", "unknown"),
                    metadata={"message_id": message_id}
                ))
            except Exception as e:
                logger.error(f"Error parsing message {message_id}: {e}")

        return result

    async def get_stream_info(self, topic: str) -> Dict[str, Any]:
        """Get information about a stream"""
        r = await self._get_redis()

        try:
            info = await r.xinfo_stream(topic)
            groups = await r.xinfo_groups(topic)

            return {
                "length": info.get("length", 0),
                "first_entry": info.get("first-entry"),
                "last_entry": info.get("last-entry"),
                "consumer_groups": len(groups),
                "groups": groups
            }
        except ResponseError:
            return {"error": f"Stream {topic} does not exist"}

    async def close(self):
        """Close all connections and stop consumers"""
        self._running = False

        # Cancel all consumer tasks
        for group_id, task in self._consumers.items():
            task.cancel()
            try:
                await task
            except asyncio.CancelledError:
                pass

        self._consumers.clear()

        # Close Redis connection
        if self._redis:
            await self._redis.close()
            self._redis = None


class EdgeTelemetryStreamer:
    """Streams edge device telemetry to Redis Streams - compatible with Kafka version"""

    def __init__(self, streams_manager: RedisStreamsManager, device_id: str):
        self.streams = streams_manager
        self.device_id = device_id
        self.topic = "edge.telemetry"

    async def stream_system_metrics(self, metrics: Dict[str, Any]):
        """Stream system resource metrics"""
        await self.streams.send_message(
            topic=self.topic,
            message={
                "device_id": self.device_id,
                "type": "system_metrics",
                "metrics": metrics
            },
            key=self.device_id
        )

    async def stream_ai_inference(self, model: str, result: Dict[str, Any]):
        """Stream AI inference results"""
        await self.streams.send_message(
            topic="edge.ai.inference",
            message={
                "device_id": self.device_id,
                "model": model,
                "result": result
            },
            key=self.device_id
        )

    async def stream_sensor_data(self, sensor_type: str, data: Dict[str, Any]):
        """Stream sensor data"""
        await self.streams.send_message(
            topic="edge.sensors",
            message={
                "device_id": self.device_id,
                "sensor_type": sensor_type,
                "data": data
            },
            key=self.device_id
        )


# Default topics (streams)
DEFAULT_STREAMS = [
    "edge.telemetry",
    "edge.ai.inference",
    "edge.sensors",
    "cloud.commands",
    "analytics.events",
    "analytics.api_events",
    "system.health",
    "models.updates"
]


async def initialize_redis_streams(
    redis_url: str = "redis://localhost:6379",
    password: Optional[str] = None
) -> RedisStreamsManager:
    """Initialize Redis Streams infrastructure with default streams"""
    manager = RedisStreamsManager(redis_url=redis_url, password=password)
    await manager.create_topics(DEFAULT_STREAMS)
    return manager


# Global streams manager instance
_streams_manager: Optional[RedisStreamsManager] = None


async def get_streams_manager(
    redis_url: str = "redis://localhost:6379",
    password: Optional[str] = None
) -> RedisStreamsManager:
    """Get or create global Redis Streams manager"""
    global _streams_manager
    if _streams_manager is None:
        _streams_manager = await initialize_redis_streams(redis_url, password)
    return _streams_manager


# Alias for Kafka compatibility
StreamsManager = RedisStreamsManager
get_kafka_manager = get_streams_manager  # Backward compatibility alias
