"""Tests for Nextcloud Talk bot integration."""

import pytest
import hmac
import hashlib
from unittest.mock import AsyncMock, patch

# Direct import to avoid edge module dependency (numpy)
import sys
sys.path.insert(0, "/home/jup/prime-spark-ai/src")
from integration.nextcloud.talk import TalkBot, TalkMessage


@pytest.fixture
def talk_bot():
    """Create talk bot with mock config."""
    return TalkBot(
        base_url="http://test.local",
        username="test",
        password="test123",
        bot_secret="a" * 64,
    )


class TestTalkMessage:
    """Test TalkMessage dataclass."""

    def test_from_webhook(self):
        """Test parsing Activity Streams 2.0 webhook payload."""
        data = {
            "actor": {"id": "users/jup", "type": "Person"},
            "target": {"id": "abc123token"},
            "object": {
                "id": "42",
                "content": '{"message": "Hello bot!"}',
            },
        }

        msg = TalkMessage.from_webhook(data)

        assert msg.actor == "jup"
        assert msg.room_token == "abc123token"
        assert msg.message == "Hello bot!"
        assert msg.message_id == 42

    def test_from_webhook_plain_content(self):
        """Test parsing webhook with plain text content."""
        data = {
            "actor": {"id": "users/admin"},
            "target": {"id": "roomtoken"},
            "object": {
                "id": "99",
                "content": "Plain text message",
            },
        }

        msg = TalkMessage.from_webhook(data)

        assert msg.actor == "admin"
        assert msg.message == "Plain text message"


class TestTalkBot:
    """Test TalkBot methods."""

    def test_sign_message(self, talk_bot):
        """Test HMAC signature generation."""
        message = "Test message"

        random_header, signature = talk_bot._sign_message(message)

        # Verify signature format
        assert len(random_header) == 64  # 32 bytes hex
        assert len(signature) == 64  # SHA256 hex

        # Verify signature is correct
        expected = hmac.new(
            talk_bot.bot_secret.encode(),
            (random_header + message).encode(),
            hashlib.sha256,
        ).hexdigest()

        assert signature == expected

    def test_verify_webhook_valid(self):
        """Test webhook signature verification - valid."""
        secret = "b" * 64
        random_header = "c" * 64
        body = b'{"test": "data"}'

        signature = hmac.new(
            secret.encode(),
            random_header.encode() + body,
            hashlib.sha256,
        ).hexdigest()

        result = TalkBot.verify_webhook(secret, random_header, signature, body)

        assert result is True

    def test_verify_webhook_invalid(self):
        """Test webhook signature verification - invalid."""
        secret = "b" * 64
        random_header = "c" * 64
        body = b'{"test": "data"}'
        bad_signature = "0" * 64

        result = TalkBot.verify_webhook(secret, random_header, bad_signature, body)

        assert result is False

    @pytest.mark.asyncio
    async def test_send_message(self, talk_bot):
        """Test sending message to room."""
        with patch("httpx.AsyncClient") as mock_client:
            mock_response = AsyncMock()
            mock_response.raise_for_status = lambda: None
            mock_response.json.return_value = {"ocs": {"data": {}}}

            mock_instance = AsyncMock()
            mock_instance.post.return_value = mock_response
            mock_instance.__aenter__.return_value = mock_instance
            mock_instance.__aexit__.return_value = None
            mock_client.return_value = mock_instance

            result = await talk_bot.send_message("roomtoken", "Hello!")

            mock_instance.post.assert_called_once()
            call_args = mock_instance.post.call_args

            # Verify URL
            assert "roomtoken" in call_args[0][0]

            # Verify headers include signature
            headers = call_args[1]["headers"]
            assert "X-Nextcloud-Talk-Bot-Random" in headers
            assert "X-Nextcloud-Talk-Bot-Signature" in headers

    @pytest.mark.asyncio
    async def test_react_to_message(self, talk_bot):
        """Test reacting to a message."""
        with patch("httpx.AsyncClient") as mock_client:
            mock_response = AsyncMock()
            mock_response.raise_for_status = lambda: None
            mock_response.json.return_value = {"ocs": {"data": {}}}

            mock_instance = AsyncMock()
            mock_instance.post.return_value = mock_response
            mock_instance.__aenter__.return_value = mock_instance
            mock_instance.__aexit__.return_value = None
            mock_client.return_value = mock_instance

            result = await talk_bot.react_to_message("roomtoken", 42, "thumbsup")

            mock_instance.post.assert_called_once()
            call_args = mock_instance.post.call_args

            # Verify URL includes message ID
            assert "42" in call_args[0][0]
