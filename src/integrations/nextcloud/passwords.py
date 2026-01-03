"""Nextcloud Passwords API client.

Note: The Passwords app by Marius Wieschollek uses a more complex
authentication flow with session tokens. This is a simplified
implementation for basic operations.

Full docs: https://git.mdns.eu/nextcloud/passwords/-/wikis/Developers/Index
"""

from dataclasses import dataclass
from typing import Optional

from .base import NextcloudClient


@dataclass
class Password:
    """Represents a password entry."""

    id: str
    label: str
    username: str
    password: str
    url: str
    notes: str = ""
    folder: str = ""
    status: int = 0
    created: int = 0
    updated: int = 0

    @classmethod
    def from_dict(cls, data: dict) -> "Password":
        """Create Password from API response."""
        return cls(
            id=data.get("id", ""),
            label=data.get("label", ""),
            username=data.get("username", ""),
            password=data.get("password", ""),
            url=data.get("url", ""),
            notes=data.get("notes", ""),
            folder=data.get("folder", ""),
            status=data.get("status", 0),
            created=data.get("created", 0),
            updated=data.get("updated", 0),
        )


@dataclass
class Folder:
    """Represents a password folder."""

    id: str
    label: str
    parent: str = ""
    created: int = 0
    updated: int = 0

    @classmethod
    def from_dict(cls, data: dict) -> "Folder":
        """Create Folder from API response."""
        return cls(
            id=data.get("id", ""),
            label=data.get("label", ""),
            parent=data.get("parent", ""),
            created=data.get("created", 0),
            updated=data.get("updated", 0),
        )


class PasswordsClient(NextcloudClient):
    """
    Client for Nextcloud Passwords app.

    Note: This requires the Passwords app by Marius Wieschollek.
    Some operations may require additional session handling if
    client-side encryption is enabled.
    """

    API_BASE = "/index.php/apps/passwords/api/1.0"

    async def list_passwords(self) -> list[Password]:
        """
        List all passwords.

        Returns:
            List of Password objects
        """
        data = await self._request("GET", f"{self.API_BASE}/password/list")
        return [Password.from_dict(p) for p in data]

    async def get_password(self, password_id: str) -> Password:
        """
        Get a single password by ID.

        Args:
            password_id: Password UUID

        Returns:
            Password object
        """
        data = await self._request(
            "POST",
            f"{self.API_BASE}/password/show",
            json={"id": password_id},
        )
        return Password.from_dict(data)

    async def create_password(
        self,
        label: str,
        password: str,
        username: str = "",
        url: str = "",
        notes: str = "",
        folder: Optional[str] = None,
    ) -> Password:
        """
        Create a new password entry.

        Args:
            label: Display name
            password: The password value
            username: Associated username
            url: Website URL
            notes: Additional notes
            folder: Folder ID (optional)

        Returns:
            Created Password object
        """
        payload = {
            "label": label,
            "password": password,
            "username": username,
            "url": url,
            "notes": notes,
        }
        if folder:
            payload["folder"] = folder

        data = await self._request(
            "POST",
            f"{self.API_BASE}/password/create",
            json=payload,
        )
        return Password.from_dict(data)

    async def update_password(self, password_id: str, **kwargs) -> Password:
        """
        Update a password entry.

        Args:
            password_id: Password UUID
            **kwargs: Fields to update

        Returns:
            Updated Password object
        """
        payload = {"id": password_id, **kwargs}
        data = await self._request(
            "PATCH",
            f"{self.API_BASE}/password/update",
            json=payload,
        )
        return Password.from_dict(data)

    async def delete_password(self, password_id: str) -> None:
        """
        Delete a password entry.

        Args:
            password_id: Password UUID
        """
        await self._request(
            "DELETE",
            f"{self.API_BASE}/password/delete",
            json={"id": password_id},
        )

    async def list_folders(self) -> list[Folder]:
        """
        List all password folders.

        Returns:
            List of Folder objects
        """
        data = await self._request("GET", f"{self.API_BASE}/folder/list")
        return [Folder.from_dict(f) for f in data]

    async def create_folder(
        self,
        label: str,
        parent: Optional[str] = None,
    ) -> Folder:
        """
        Create a new folder.

        Args:
            label: Folder name
            parent: Parent folder ID (optional)

        Returns:
            Created Folder object
        """
        payload = {"label": label}
        if parent:
            payload["parent"] = parent

        data = await self._request(
            "POST",
            f"{self.API_BASE}/folder/create",
            json=payload,
        )
        return Folder.from_dict(data)

    async def search_passwords(self, query: str) -> list[Password]:
        """
        Search passwords by label or URL.

        Args:
            query: Search query

        Returns:
            List of matching Password objects
        """
        all_passwords = await self.list_passwords()
        query_lower = query.lower()
        return [
            p
            for p in all_passwords
            if query_lower in p.label.lower() or query_lower in p.url.lower()
        ]
