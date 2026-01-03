"""Nextcloud Talk bot client."""

import hashlib
import hmac
import secrets
from dataclasses import dataclass
from typing import Optional

import httpx

from .base import NextcloudClient


@dataclass
class TalkMessage:
    """Represents a Talk message."""

    id: int
    token: str  # room token
    actor_type: str
    actor_id: str
    actor_display_name: str
    message: str
    timestamp: int
    message_type: str = "comment"


class TalkBot(NextcloudClient):
    """Client for Nextcloud Talk bot API."""

    def __init__(
        self,
        base_url: str,
        username: str,
        app_password: str,
        bot_secret: str,
    ):
        """
        Initialize Talk bot client.

        Args:
            base_url: Nextcloud URL
            username: Username
            app_password: App password
            bot_secret: 64-character hex secret for HMAC signing
        """
        super().__init__(base_url, username, app_password)
        self.bot_secret = bot_secret

    def _sign_message(self, message: str) -> tuple[str, str]:
        """
        Generate HMAC signature for bot message.

        Args:
            message: Message to sign

        Returns:
            Tuple of (random_header, signature)
        """
        random_header = secrets.token_hex(32)
        message_to_sign = random_header + message
        signature = hmac.new(
            self.bot_secret.encode(),
            message_to_sign.encode(),
            hashlib.sha256,
        ).hexdigest()
        return random_header, signature

    async def send_message(
        self,
        room_token: str,
        message: str,
        reply_to: Optional[int] = None,
    ) -> dict:
        """
        Send a message to a Talk room as the bot.

        Args:
            room_token: Room token (e.g., "x2rxnbwx")
            message: Message text (markdown supported)
            reply_to: Optional message ID to reply to

        Returns:
            API response
        """
        random_header, signature = self._sign_message(message)

        payload = {"message": message}
        if reply_to:
            payload["replyTo"] = reply_to

        async with httpx.AsyncClient(timeout=30.0) as client:
            resp = await client.post(
                f"{self.base_url}/ocs/v2.php/apps/spreed/api/v1/bot/{room_token}/message",
                headers={
                    "Content-Type": "application/json",
                    "Accept": "application/json",
                    "OCS-APIRequest": "true",
                    "X-Nextcloud-Talk-Bot-Random": random_header,
                    "X-Nextcloud-Talk-Bot-Signature": signature,
                },
                json=payload,
            )
            resp.raise_for_status()
            return resp.json()

    async def react_to_message(
        self,
        room_token: str,
        message_id: int,
        reaction: str,
    ) -> dict:
        """
        React to a message with an emoji.

        Args:
            room_token: Room token
            message_id: Message ID to react to
            reaction: Emoji reaction (e.g., "👍")

        Returns:
            API response
        """
        random_header, signature = self._sign_message(reaction)

        async with httpx.AsyncClient(timeout=30.0) as client:
            resp = await client.post(
                f"{self.base_url}/ocs/v2.php/apps/spreed/api/v1/bot/{room_token}/reaction/{message_id}",
                headers={
                    "Content-Type": "application/json",
                    "Accept": "application/json",
                    "OCS-APIRequest": "true",
                    "X-Nextcloud-Talk-Bot-Random": random_header,
                    "X-Nextcloud-Talk-Bot-Signature": signature,
                },
                json={"reaction": reaction},
            )
            resp.raise_for_status()
            return resp.json()

    async def list_rooms(self) -> list[dict]:
        """
        List all Talk rooms the user has access to.

        Returns:
            List of room dictionaries
        """
        return await self._request_ocs(
            "GET",
            "/ocs/v2.php/apps/spreed/api/v4/room",
        )

    async def get_room_messages(
        self,
        room_token: str,
        limit: int = 100,
        look_into_future: int = 0,
    ) -> list[TalkMessage]:
        """
        Get messages from a room.

        Args:
            room_token: Room token
            limit: Max messages to return
            look_into_future: 0 for past, 1 for future (polling)

        Returns:
            List of TalkMessage objects
        """
        data = await self._request_ocs(
            "GET",
            f"/ocs/v2.php/apps/spreed/api/v1/chat/{room_token}",
            params={
                "limit": limit,
                "lookIntoFuture": look_into_future,
            },
        )
        return [
            TalkMessage(
                id=m.get("id", 0),
                token=room_token,
                actor_type=m.get("actorType", ""),
                actor_id=m.get("actorId", ""),
                actor_display_name=m.get("actorDisplayName", ""),
                message=m.get("message", ""),
                timestamp=m.get("timestamp", 0),
                message_type=m.get("messageType", "comment"),
            )
            for m in data
        ]

    @staticmethod
    def verify_webhook(
        secret: str,
        random_header: str,
        signature: str,
        body: bytes,
    ) -> bool:
        """
        Verify incoming webhook signature from Nextcloud Talk.

        Args:
            secret: Bot secret
            random_header: X-Nextcloud-Talk-Bot-Random header
            signature: X-Nextcloud-Talk-Bot-Signature header
            body: Raw request body

        Returns:
            True if signature is valid
        """
        expected = hmac.new(
            secret.encode(),
            random_header.encode() + body,
            hashlib.sha256,
        ).hexdigest()
        return hmac.compare_digest(expected.lower(), signature.lower())

    def verify_webhook_sync(
        self,
        random_header: str,
        signature: str,
        body: bytes,
    ) -> bool:
        """Instance method version of verify_webhook."""
        return self.verify_webhook(
            self.bot_secret,
            random_header,
            signature,
            body,
        )
