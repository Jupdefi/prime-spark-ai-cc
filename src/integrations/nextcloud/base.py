"""Base Nextcloud client with common functionality."""

import httpx
from typing import Any


class NextcloudClient:
    """Base client for Nextcloud API interactions."""

    def __init__(self, base_url: str, username: str, app_password: str):
        """
        Initialize Nextcloud client.

        Args:
            base_url: Nextcloud instance URL (e.g., https://nextcloud.example.com)
            username: Nextcloud username
            app_password: App password (not main password)
        """
        self.base_url = base_url.rstrip("/")
        self.auth = (username, app_password)
        self.headers = {
            "Accept": "application/json",
            "OCS-APIRequest": "true",
            "Content-Type": "application/json",
        }

    async def _request(
        self,
        method: str,
        endpoint: str,
        **kwargs: Any,
    ) -> dict:
        """
        Make an authenticated request to Nextcloud API.

        Args:
            method: HTTP method (GET, POST, PUT, DELETE)
            endpoint: API endpoint path
            **kwargs: Additional arguments for httpx

        Returns:
            JSON response as dictionary
        """
        async with httpx.AsyncClient(timeout=30.0) as client:
            resp = await client.request(
                method,
                f"{self.base_url}{endpoint}",
                auth=self.auth,
                headers=self.headers,
                **kwargs,
            )
            resp.raise_for_status()
            return resp.json() if resp.content else {}

    async def _request_ocs(
        self,
        method: str,
        endpoint: str,
        **kwargs: Any,
    ) -> dict:
        """
        Make OCS API request (returns data from ocs.data).

        Args:
            method: HTTP method
            endpoint: OCS API endpoint
            **kwargs: Additional arguments

        Returns:
            Data portion of OCS response
        """
        result = await self._request(method, endpoint, **kwargs)
        if "ocs" in result and "data" in result["ocs"]:
            return result["ocs"]["data"]
        return result

    def sync_request(
        self,
        method: str,
        endpoint: str,
        **kwargs: Any,
    ) -> dict:
        """Synchronous version of _request for non-async contexts."""
        with httpx.Client(timeout=30.0) as client:
            resp = client.request(
                method,
                f"{self.base_url}{endpoint}",
                auth=self.auth,
                headers=self.headers,
                **kwargs,
            )
            resp.raise_for_status()
            return resp.json() if resp.content else {}
