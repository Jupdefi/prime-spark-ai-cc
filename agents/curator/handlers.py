"""Message handlers for Curator agent Talk integration."""

import re
from dataclasses import dataclass
from enum import Enum
from typing import Optional


class Intent(Enum):
    """Recognized user intents."""

    CATEGORIZE = "categorize"
    SEARCH = "search"
    SUMMARY = "summary"
    CREATE_NOTE = "create_note"
    LIST_NOTES = "list_notes"
    HELP = "help"
    UNKNOWN = "unknown"


@dataclass
class ParsedMessage:
    """Parsed user message with intent and parameters."""

    intent: Intent
    query: Optional[str] = None
    category: Optional[str] = None
    title: Optional[str] = None
    content: Optional[str] = None
    raw_message: str = ""


class MessageHandler:
    """Parses and routes Talk messages to appropriate handlers."""

    # Intent patterns
    PATTERNS = {
        Intent.CATEGORIZE: [
            r"^categorize",
            r"^organize",
            r"^sort\s+notes?",
            r"^auto[- ]?tag",
        ],
        Intent.SEARCH: [
            r"^find\s+(.+)",
            r"^search\s+(.+)",
            r"^look\s+for\s+(.+)",
            r"^where\s+is\s+(.+)",
        ],
        Intent.SUMMARY: [
            r"^summary",
            r"^status",
            r"^overview",
            r"^stats?",
            r"^report",
        ],
        Intent.CREATE_NOTE: [
            r"^note:\s*(.+)",
            r"^create\s+note:\s*(.+)",
            r"^add\s+note:\s*(.+)",
            r"^remember:\s*(.+)",
        ],
        Intent.LIST_NOTES: [
            r"^list\s+notes?",
            r"^show\s+notes?",
            r"^my\s+notes?",
            r"^notes?\s+in\s+(.+)",
        ],
        Intent.HELP: [
            r"^help",
            r"^\?$",
            r"^what\s+can\s+you",
            r"^commands?",
        ],
    }

    def parse(self, message: str) -> ParsedMessage:
        """
        Parse a user message to extract intent and parameters.

        Args:
            message: Raw message text

        Returns:
            ParsedMessage with intent and extracted parameters
        """
        message = message.strip()
        message_lower = message.lower()

        for intent, patterns in self.PATTERNS.items():
            for pattern in patterns:
                match = re.match(pattern, message_lower)
                if match:
                    parsed = ParsedMessage(
                        intent=intent,
                        raw_message=message,
                    )

                    # Extract captured groups
                    if match.groups():
                        captured = match.group(1)
                        if intent == Intent.SEARCH:
                            parsed.query = captured
                        elif intent == Intent.CREATE_NOTE:
                            # Parse "title: content" format
                            if ":" in captured:
                                parts = captured.split(":", 1)
                                parsed.title = parts[0].strip()
                                parsed.content = parts[1].strip() if len(parts) > 1 else ""
                            else:
                                parsed.title = captured[:50]
                                parsed.content = captured
                        elif intent == Intent.LIST_NOTES:
                            parsed.category = captured

                    return parsed

        return ParsedMessage(intent=Intent.UNKNOWN, raw_message=message)

    def format_help(self) -> str:
        """Generate help message."""
        return """🤖 **Curator Commands**

**Organization:**
• `categorize` - Auto-categorize uncategorized notes
• `organize` - Same as categorize

**Search:**
• `find <query>` - Search notes by content
• `search <query>` - Same as find

**Notes:**
• `list notes` - Show recent notes
• `notes in <category>` - Show notes in category
• `note: <title>: <content>` - Create a new note
• `remember: <content>` - Quick note to Inbox

**Status:**
• `summary` - Daily overview
• `stats` - Note statistics

**Help:**
• `help` - Show this message"""

    def format_error(self, error: str) -> str:
        """Format an error message."""
        return f"❌ **Error:** {error}"

    def format_success(self, message: str) -> str:
        """Format a success message."""
        return f"✅ {message}"

    def format_note_list(self, notes: list, title: str = "Notes") -> str:
        """Format a list of notes for display."""
        if not notes:
            return f"📝 **{title}:** No notes found"

        lines = [f"📝 **{title}** ({len(notes)} notes)", ""]
        for note in notes[:10]:  # Limit to 10
            category = f"[{note.category}]" if note.category else "[Inbox]"
            fav = "⭐ " if note.favorite else ""
            lines.append(f"• {fav}{category} {note.title[:40]}")

        if len(notes) > 10:
            lines.append(f"... and {len(notes) - 10} more")

        return "\n".join(lines)

    def format_categorization_result(self, results: list) -> str:
        """Format categorization results."""
        if not results:
            return "✅ All notes are already categorized!"

        lines = [f"📂 **Categorized {len(results)} notes:**", ""]
        for r in results[:5]:
            lines.append(f"• '{r['title'][:30]}' → {r['new_category']}")

        if len(results) > 5:
            lines.append(f"... and {len(results) - 5} more")

        return "\n".join(lines)

    def format_summary(self, stats: dict) -> str:
        """Format daily summary."""
        lines = [
            "📊 **Daily Summary**",
            "",
            f"**Total Notes:** {stats.get('total', 0)}",
            "",
            "**By Category:**",
        ]

        for cat, count in sorted(stats.get("by_category", {}).items()):
            lines.append(f"• {cat}: {count}")

        if stats.get("uncategorized", 0) > 0:
            lines.append("")
            lines.append(f"⚠️ **Uncategorized:** {stats['uncategorized']}")

        return "\n".join(lines)
