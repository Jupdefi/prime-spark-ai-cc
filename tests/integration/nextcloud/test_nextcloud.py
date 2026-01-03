"""Integration tests for Nextcloud API wrappers."""

import asyncio
import os

import pytest

from src.integrations.nextcloud import NotesClient, TalkBot


# Get credentials from environment
NC_URL = os.environ.get("NC_URL", "https://primecore2.tailf63d71.ts.net")
NC_USER = os.environ.get("NC_USER", "admin")
NC_PASSWORD = os.environ.get("NC_PASSWORD", "")
NC_BOT_SECRET = os.environ.get("NC_TALK_BOT_SECRET", "")

# Room tokens
ROOM_COMMAND = "uacct5s3"
ROOM_DEV = "net267cd"
ROOM_RESEARCH = "qrkyivhv"
ROOM_ALERTS = "fg2edbb5"


@pytest.fixture
def notes_client():
    """Create Notes client."""
    return NotesClient(NC_URL, NC_USER, NC_PASSWORD)


@pytest.fixture
def talk_bot():
    """Create Talk bot client."""
    return TalkBot(NC_URL, NC_USER, NC_PASSWORD, NC_BOT_SECRET)


@pytest.mark.asyncio
async def test_notes_list(notes_client):
    """Test listing notes."""
    notes = await notes_client.list_notes()
    print(f"Found {len(notes)} notes")
    assert isinstance(notes, list)


@pytest.mark.asyncio
async def test_notes_crud(notes_client):
    """Test create, read, update, delete for notes."""
    # Create
    note = await notes_client.create_note(
        title="Test Note from Prime Spark",
        content="This is a test note created by the integration test.",
        category="Tasks/PrimeSpark",
    )
    print(f"Created note: {note.id}")
    assert note.id > 0
    assert note.title == "Test Note from Prime Spark"

    # Read
    fetched = await notes_client.get_note(note.id)
    assert fetched.id == note.id

    # Update
    updated = await notes_client.update_note(note.id, category="Tasks/Completed")
    assert updated.category == "Tasks/Completed"

    # Delete
    await notes_client.delete_note(note.id)
    print("Deleted test note")


@pytest.mark.asyncio
async def test_talk_send_message(talk_bot):
    """Test sending a message to Talk."""
    if not NC_BOT_SECRET:
        pytest.skip("NC_TALK_BOT_SECRET not set")

    result = await talk_bot.send_message(
        ROOM_COMMAND,
        "🤖 **Prime Spark Test** - Integration test successful!",
    )
    print(f"Sent message: {result}")
    assert "ocs" in result or "message" in str(result).lower()


async def main():
    """Run tests manually."""
    print("=" * 50)
    print("Nextcloud Integration Test")
    print("=" * 50)

    if not NC_PASSWORD:
        print("ERROR: NC_PASSWORD environment variable not set")
        return

    # Test Notes
    print("\n[1] Testing Notes API...")
    notes = NotesClient(NC_URL, NC_USER, NC_PASSWORD)

    all_notes = await notes.list_notes()
    print(f"    Found {len(all_notes)} notes")

    test_note = await notes.create_note(
        title="Prime Spark Test",
        content="Automated test note - safe to delete",
        category="Tasks/PrimeSpark",
    )
    print(f"    Created note ID: {test_note.id}")

    await notes.delete_note(test_note.id)
    print("    Deleted test note")

    # Test Talk
    if NC_BOT_SECRET:
        print("\n[2] Testing Talk Bot...")
        talk = TalkBot(NC_URL, NC_USER, NC_PASSWORD, NC_BOT_SECRET)

        await talk.send_message(
            ROOM_COMMAND,
            "🤖 **Prime Spark** - System test completed successfully!",
        )
        print(f"    Sent message to Prime-Command room")
    else:
        print("\n[2] Skipping Talk test (NC_TALK_BOT_SECRET not set)")

    print("\n" + "=" * 50)
    print("All tests passed!")
    print("=" * 50)


if __name__ == "__main__":
    asyncio.run(main())
