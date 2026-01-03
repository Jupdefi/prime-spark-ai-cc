"""Nextcloud Notes API client."""

from dataclasses import dataclass
from typing import Optional

from .base import NextcloudClient


@dataclass
class Note:
    """Represents a Nextcloud Note."""

    id: int
    title: str
    content: str
    category: str
    favorite: bool
    modified: int
    etag: str = ""
    readonly: bool = False

    @classmethod
    def from_dict(cls, data: dict) -> "Note":
        """Create Note from API response dict."""
        return cls(
            id=data.get("id", 0),
            title=data.get("title", ""),
            content=data.get("content", ""),
            category=data.get("category", ""),
            favorite=data.get("favorite", False),
            modified=data.get("modified", 0),
            etag=data.get("etag", ""),
            readonly=data.get("readonly", False),
        )


class NotesClient(NextcloudClient):
    """Client for Nextcloud Notes API."""

    API_BASE = "/index.php/apps/notes/api/v1"

    async def list_notes(self, category: Optional[str] = None) -> list[Note]:
        """
        List all notes, optionally filtered by category.

        Args:
            category: Filter by category prefix (e.g., "Tasks/")

        Returns:
            List of Note objects
        """
        data = await self._request("GET", f"{self.API_BASE}/notes")
        notes = [Note.from_dict(n) for n in data]
        if category:
            notes = [n for n in notes if n.category.startswith(category)]
        return notes

    async def get_note(self, note_id: int) -> Note:
        """
        Get a single note by ID.

        Args:
            note_id: Note ID

        Returns:
            Note object
        """
        data = await self._request("GET", f"{self.API_BASE}/notes/{note_id}")
        return Note.from_dict(data)

    async def create_note(
        self,
        title: str,
        content: str,
        category: str = "",
        favorite: bool = False,
    ) -> Note:
        """
        Create a new note.

        Args:
            title: Note title
            content: Note content (markdown supported)
            category: Category path (e.g., "Tasks/Active")
            favorite: Mark as favorite

        Returns:
            Created Note object
        """
        data = await self._request(
            "POST",
            f"{self.API_BASE}/notes",
            json={
                "title": title,
                "content": content,
                "category": category,
                "favorite": favorite,
            },
        )
        return Note.from_dict(data)

    async def update_note(self, note_id: int, **kwargs) -> Note:
        """
        Update note properties.

        Args:
            note_id: Note ID to update
            **kwargs: Properties to update (title, content, category, favorite)

        Returns:
            Updated Note object
        """
        data = await self._request(
            "PUT",
            f"{self.API_BASE}/notes/{note_id}",
            json=kwargs,
        )
        return Note.from_dict(data)

    async def delete_note(self, note_id: int) -> None:
        """
        Delete a note.

        Args:
            note_id: Note ID to delete
        """
        await self._request("DELETE", f"{self.API_BASE}/notes/{note_id}")

    async def search_notes(self, query: str) -> list[Note]:
        """
        Search notes by content (client-side search).

        Args:
            query: Search query

        Returns:
            List of matching Note objects
        """
        all_notes = await self.list_notes()
        query_lower = query.lower()
        return [
            n
            for n in all_notes
            if query_lower in n.title.lower() or query_lower in n.content.lower()
        ]

    async def get_notes_by_category(self, category: str) -> list[Note]:
        """
        Get all notes in a specific category.

        Args:
            category: Exact category name

        Returns:
            List of Note objects in that category
        """
        all_notes = await self.list_notes()
        return [n for n in all_notes if n.category == category]

    async def move_note_to_category(self, note_id: int, category: str) -> Note:
        """
        Move a note to a different category.

        Args:
            note_id: Note ID
            category: Target category

        Returns:
            Updated Note object
        """
        return await self.update_note(note_id, category=category)
