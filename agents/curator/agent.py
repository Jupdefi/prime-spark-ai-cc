"""Curator Agent - Main agent implementation."""

import asyncio
import logging
import os
from datetime import datetime
from typing import Optional

from src.integrations.nextcloud import NotesClient, TalkBot, Note
from .categorizer import NoteCategorizer
from .handlers import MessageHandler, Intent, ParsedMessage

logger = logging.getLogger(__name__)


class CuratorAgent:
    """
    Curator Agent for Nextcloud organization.

    Responsibilities:
    - Auto-categorize notes based on content
    - Surface relevant context for other agents
    - Respond to Talk messages
    - Send daily summaries
    """

    def __init__(
        self,
        nc_url: str,
        nc_user: str,
        nc_password: str,
        bot_secret: str,
        llm_endpoint: Optional[str] = None,
    ):
        """
        Initialize Curator agent.

        Args:
            nc_url: Nextcloud base URL
            nc_user: Nextcloud username
            nc_password: App password
            bot_secret: Talk bot secret for HMAC signing
            llm_endpoint: Optional LLM endpoint for advanced categorization
        """
        self.notes = NotesClient(nc_url, nc_user, nc_password)
        self.talk = TalkBot(nc_url, nc_user, nc_password, bot_secret)
        self.categorizer = NoteCategorizer()
        self.handler = MessageHandler()
        self.llm_endpoint = llm_endpoint

        # Room tokens (from config)
        self.rooms = {
            "command": os.environ.get("NC_ROOM_COMMAND", "uacct5s3"),
            "dev": os.environ.get("NC_ROOM_DEV", "net267cd"),
            "research": os.environ.get("NC_ROOM_RESEARCH", "qrkyivhv"),
            "alerts": os.environ.get("NC_ROOM_ALERTS", "fg2edbb5"),
        }

    async def process_new_notes(self) -> list[dict]:
        """
        Check for uncategorized notes and categorize them.

        Returns:
            List of categorization results
        """
        all_notes = await self.notes.list_notes()
        results = []

        for note in all_notes:
            # Skip already categorized notes
            if note.category and note.category != "Inbox":
                continue

            # Categorize
            match = self.categorizer.categorize(note)

            if match.category != "Inbox":
                await self.notes.update_note(note.id, category=match.category)
                results.append({
                    "note_id": note.id,
                    "title": note.title,
                    "old_category": note.category or "Inbox",
                    "new_category": match.category,
                    "confidence": match.confidence,
                    "matched_keywords": match.matched_keywords,
                })
                logger.info(
                    f"Categorized note '{note.title}' -> {match.category} "
                    f"(confidence: {match.confidence:.2f})"
                )

        return results

    async def search_notes(self, query: str, limit: int = 5) -> list[Note]:
        """
        Search notes by content.

        Args:
            query: Search query
            limit: Maximum results

        Returns:
            List of matching notes
        """
        results = await self.notes.search_notes(query)
        return results[:limit]

    async def get_context_notes(
        self,
        query: str,
        limit: int = 5,
    ) -> list[dict]:
        """
        Get notes relevant to a query for context injection.

        Args:
            query: Context query
            limit: Maximum notes to return

        Returns:
            List of note summaries for context
        """
        notes = await self.search_notes(query, limit)
        return [
            {
                "id": n.id,
                "title": n.title,
                "category": n.category,
                "preview": n.content[:200],
                "modified": n.modified,
            }
            for n in notes
        ]

    async def get_stats(self) -> dict:
        """
        Get note statistics.

        Returns:
            Dictionary with stats
        """
        all_notes = await self.notes.list_notes()

        by_category = {}
        uncategorized = 0

        for note in all_notes:
            cat = note.category or "Inbox"
            by_category[cat] = by_category.get(cat, 0) + 1
            if cat == "Inbox":
                uncategorized += 1

        return {
            "total": len(all_notes),
            "by_category": by_category,
            "uncategorized": uncategorized,
            "timestamp": datetime.now().isoformat(),
        }

    async def handle_message(
        self,
        room_token: str,
        user: str,
        message: str,
    ) -> str:
        """
        Handle incoming Talk message.

        Args:
            room_token: Talk room token
            user: User who sent the message
            message: Message content

        Returns:
            Response message
        """
        parsed = self.handler.parse(message)
        logger.info(f"Parsed message from {user}: {parsed.intent.value}")

        try:
            if parsed.intent == Intent.HELP:
                return self.handler.format_help()

            elif parsed.intent == Intent.CATEGORIZE:
                results = await self.process_new_notes()
                return self.handler.format_categorization_result(results)

            elif parsed.intent == Intent.SEARCH:
                notes = await self.search_notes(parsed.query or "")
                return self.handler.format_note_list(
                    notes,
                    f"Search: {parsed.query}",
                )

            elif parsed.intent == Intent.SUMMARY:
                stats = await self.get_stats()
                return self.handler.format_summary(stats)

            elif parsed.intent == Intent.LIST_NOTES:
                if parsed.category:
                    notes = await self.notes.list_notes(category=parsed.category)
                else:
                    notes = await self.notes.list_notes()
                return self.handler.format_note_list(notes)

            elif parsed.intent == Intent.CREATE_NOTE:
                note = await self.notes.create_note(
                    title=parsed.title or "Quick Note",
                    content=parsed.content or parsed.raw_message,
                    category="Inbox",
                )
                # Auto-categorize the new note
                match = self.categorizer.categorize(note)
                if match.category != "Inbox":
                    await self.notes.update_note(note.id, category=match.category)
                    return self.handler.format_success(
                        f"Note created and categorized as {match.category}"
                    )
                return self.handler.format_success(
                    f"Note created in Inbox (ID: {note.id})"
                )

            else:
                return self.handler.format_help()

        except Exception as e:
            logger.error(f"Error handling message: {e}")
            return self.handler.format_error(str(e))

    async def send_daily_summary(self, room_token: Optional[str] = None):
        """
        Send daily summary to Talk room.

        Args:
            room_token: Target room (defaults to command room)
        """
        room = room_token or self.rooms["command"]
        stats = await self.get_stats()
        summary = self.handler.format_summary(stats)
        await self.talk.send_message(room, summary)
        logger.info(f"Sent daily summary to room {room}")

    async def notify(self, message: str, room: str = "alerts"):
        """
        Send a notification to a Talk room.

        Args:
            message: Notification message
            room: Room key (command, dev, research, alerts)
        """
        room_token = self.rooms.get(room, self.rooms["alerts"])
        await self.talk.send_message(room_token, message)

    async def run_maintenance(self):
        """Run maintenance tasks (categorization, archiving)."""
        logger.info("Running Curator maintenance...")

        # Auto-categorize new notes
        results = await self.process_new_notes()
        if results:
            logger.info(f"Categorized {len(results)} notes")

        # Check for notes to archive
        all_notes = await self.notes.list_notes()
        archived = 0
        for note in all_notes:
            if self.categorizer.should_archive(note):
                year = datetime.now().year
                await self.notes.update_note(
                    note.id,
                    category=f"Archive/{year}",
                )
                archived += 1

        if archived:
            logger.info(f"Archived {archived} old notes")

        return {
            "categorized": len(results),
            "archived": archived,
        }


# Factory function for creating agent from environment
def create_curator_agent() -> CuratorAgent:
    """Create Curator agent from environment variables."""
    return CuratorAgent(
        nc_url=os.environ.get("NC_URL", "https://primecore2.tailf63d71.ts.net"),
        nc_user=os.environ.get("NC_USER", "admin"),
        nc_password=os.environ["NC_PASSWORD"],
        bot_secret=os.environ["NC_TALK_BOT_SECRET"],
        llm_endpoint=os.environ.get("LLM_ENDPOINT"),
    )


# CLI for testing
async def main():
    """Test the Curator agent."""
    import sys

    agent = create_curator_agent()

    if len(sys.argv) > 1:
        command = " ".join(sys.argv[1:])
        response = await agent.handle_message("test", "cli", command)
        print(response)
    else:
        # Run maintenance
        result = await agent.run_maintenance()
        print(f"Maintenance complete: {result}")

        # Send summary
        stats = await agent.get_stats()
        print(f"\nStats: {stats}")


if __name__ == "__main__":
    logging.basicConfig(level=logging.INFO)
    asyncio.run(main())
