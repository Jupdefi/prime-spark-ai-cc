"""Tests for Nextcloud Notes integration."""

import pytest
from unittest.mock import AsyncMock, patch, MagicMock

# Direct import to avoid edge module dependency (numpy)
import sys
sys.path.insert(0, "/home/jup/prime-spark-ai/src")
from integration.nextcloud.notes import NotesClient, Note


@pytest.fixture
def mock_notes_response():
    """Sample notes API response."""
    return [
        {
            "id": 1,
            "title": "Test Note",
            "content": "Test content",
            "category": "Ideas/Technical",
            "favorite": False,
            "modified": 1704067200,
            "etag": "abc123",
            "readonly": False,
        },
        {
            "id": 2,
            "title": "Inbox Note",
            "content": "Uncategorized content",
            "category": "",
            "favorite": True,
            "modified": 1704067300,
            "etag": "def456",
            "readonly": False,
        },
    ]


@pytest.fixture
def notes_client():
    """Create notes client with mock config."""
    return NotesClient(
        base_url="http://test.local",
        username="test",
        password="test123",
    )


class TestNote:
    """Test Note dataclass."""

    def test_from_api(self):
        """Test creating Note from API response."""
        data = {
            "id": 1,
            "title": "Test",
            "content": "Content",
            "category": "Ideas",
            "favorite": True,
            "modified": 1704067200,
        }

        note = Note.from_api(data)

        assert note.id == 1
        assert note.title == "Test"
        assert note.content == "Content"
        assert note.category == "Ideas"
        assert note.favorite is True
        assert note.modified == 1704067200

    def test_from_api_missing_fields(self):
        """Test Note creation with missing optional fields."""
        data = {"id": 1}

        note = Note.from_api(data)

        assert note.id == 1
        assert note.title == ""
        assert note.content == ""
        assert note.category == ""
        assert note.favorite is False


class TestNotesClient:
    """Test NotesClient methods."""

    @pytest.mark.asyncio
    async def test_list_notes(self, notes_client, mock_notes_response):
        """Test listing all notes."""
        with patch.object(notes_client, "get", new_callable=AsyncMock) as mock_get:
            mock_get.return_value = mock_notes_response

            notes = await notes_client.list_notes()

            assert len(notes) == 2
            assert notes[0].title == "Test Note"
            assert notes[1].title == "Inbox Note"

    @pytest.mark.asyncio
    async def test_list_notes_by_category(self, notes_client, mock_notes_response):
        """Test filtering notes by category."""
        with patch.object(notes_client, "get", new_callable=AsyncMock) as mock_get:
            mock_get.return_value = mock_notes_response

            notes = await notes_client.list_notes(category="Ideas")

            assert len(notes) == 1
            assert notes[0].category == "Ideas/Technical"

    @pytest.mark.asyncio
    async def test_get_note(self, notes_client):
        """Test getting single note."""
        mock_response = {
            "id": 1,
            "title": "Single Note",
            "content": "Content here",
            "category": "Reference",
            "favorite": False,
            "modified": 1704067200,
        }

        with patch.object(notes_client, "get", new_callable=AsyncMock) as mock_get:
            mock_get.return_value = mock_response

            note = await notes_client.get_note(1)

            assert note.id == 1
            assert note.title == "Single Note"
            mock_get.assert_called_once()

    @pytest.mark.asyncio
    async def test_create_note(self, notes_client):
        """Test creating a note."""
        mock_response = {
            "id": 99,
            "title": "New Note",
            "content": "New content",
            "category": "Tasks",
            "favorite": False,
            "modified": 1704067200,
        }

        with patch.object(notes_client, "post", new_callable=AsyncMock) as mock_post:
            mock_post.return_value = mock_response

            note = await notes_client.create_note(
                title="New Note",
                content="New content",
                category="Tasks",
            )

            assert note.id == 99
            assert note.title == "New Note"
            mock_post.assert_called_once()

    @pytest.mark.asyncio
    async def test_update_note(self, notes_client):
        """Test updating a note."""
        mock_response = {
            "id": 1,
            "title": "Updated Title",
            "content": "Content",
            "category": "Ideas",
            "favorite": True,
            "modified": 1704067300,
        }

        with patch.object(notes_client, "put", new_callable=AsyncMock) as mock_put:
            mock_put.return_value = mock_response

            note = await notes_client.update_note(
                1,
                title="Updated Title",
                favorite=True,
            )

            assert note.title == "Updated Title"
            assert note.favorite is True

    @pytest.mark.asyncio
    async def test_delete_note(self, notes_client):
        """Test deleting a note."""
        with patch.object(notes_client, "delete", new_callable=AsyncMock) as mock_delete:
            mock_delete.return_value = {}

            await notes_client.delete_note(1)

            mock_delete.assert_called_once()

    @pytest.mark.asyncio
    async def test_search_notes(self, notes_client, mock_notes_response):
        """Test searching notes."""
        with patch.object(notes_client, "get", new_callable=AsyncMock) as mock_get:
            mock_get.return_value = mock_notes_response

            results = await notes_client.search_notes("test")

            assert len(results) == 1
            assert "Test" in results[0].title
