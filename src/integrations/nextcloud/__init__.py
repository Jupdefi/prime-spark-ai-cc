"""Nextcloud integration for Prime Spark AI."""

from .base import NextcloudClient
from .notes import NotesClient, Note
from .talk import TalkBot
from .passwords import PasswordsClient

__all__ = [
    "NextcloudClient",
    "NotesClient",
    "Note",
    "TalkBot",
    "PasswordsClient",
]
