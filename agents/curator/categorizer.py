"""Note categorization logic for Curator agent."""

import re
from dataclasses import dataclass
from typing import Optional

from src.integrations.nextcloud import Note


@dataclass
class CategoryMatch:
    """Result of category matching."""

    category: str
    confidence: float
    matched_keywords: list[str]


class NoteCategorizer:
    """Categorizes notes based on content analysis."""

    # Category definitions with keywords and patterns
    CATEGORIES = {
        "Ideas/Technical": {
            "keywords": [
                "code", "api", "system", "architecture", "bug", "feature",
                "function", "class", "database", "server", "deploy", "docker",
                "kubernetes", "python", "javascript", "typescript", "rust",
                "algorithm", "optimize", "refactor", "debug", "error",
            ],
            "patterns": [
                r"```\w+",  # Code blocks
                r"def \w+\(",  # Python functions
                r"function \w+\(",  # JS functions
                r"class \w+",  # Class definitions
                r"import \w+",  # Import statements
            ],
        },
        "Ideas/Creative": {
            "keywords": [
                "design", "ui", "ux", "concept", "brainstorm", "idea",
                "mockup", "wireframe", "prototype", "user", "experience",
                "interface", "visual", "color", "layout", "style",
            ],
            "patterns": [],
        },
        "Ideas/Personal": {
            "keywords": [
                "thought", "reflection", "journal", "feeling", "personal",
                "life", "goal", "dream", "wish", "hope", "remember",
            ],
            "patterns": [],
        },
        "Tasks/Active": {
            "keywords": [
                "todo", "task", "need to", "must", "should", "will",
                "deadline", "urgent", "priority", "asap", "today",
                "tomorrow", "this week",
            ],
            "patterns": [
                r"\[ \]",  # Unchecked checkbox
                r"- \[ \]",  # Markdown todo
                r"TODO:",  # TODO marker
                r"FIXME:",  # FIXME marker
            ],
        },
        "Tasks/PrimeSpark": {
            "keywords": [
                "agent", "ray", "cluster", "primespark", "primecore",
                "curator", "supervisor", "langchain", "langgraph",
                "nextcloud", "flowise", "n8n", "workflow",
            ],
            "patterns": [],
        },
        "Tasks/Completed": {
            "keywords": [
                "done", "completed", "finished", "resolved", "fixed",
                "shipped", "deployed", "released",
            ],
            "patterns": [
                r"\[x\]",  # Checked checkbox
                r"- \[x\]",  # Markdown done
                r"DONE:",  # DONE marker
            ],
        },
        "Reference/Technical": {
            "keywords": [
                "documentation", "howto", "guide", "reference", "tutorial",
                "example", "snippet", "template", "cheatsheet", "manual",
            ],
            "patterns": [],
        },
        "Reference/Links": {
            "keywords": [],
            "patterns": [
                r"https?://\S+",  # URLs
                r"\[.+\]\(.+\)",  # Markdown links
            ],
        },
        "Projects/Active": {
            "keywords": [
                "project", "milestone", "sprint", "epic", "story",
                "roadmap", "timeline", "planning",
            ],
            "patterns": [],
        },
        "Meetings/Notes": {
            "keywords": [
                "meeting", "call", "sync", "standup", "retro",
                "review", "discussion", "agenda", "minutes", "action items",
            ],
            "patterns": [
                r"attendees?:",  # Attendees list
                r"date:\s*\d",  # Date marker
            ],
        },
    }

    DEFAULT_CATEGORY = "Inbox"
    MIN_CONFIDENCE = 0.3

    def categorize(self, note: Note) -> CategoryMatch:
        """
        Analyze note content and determine best category.

        Args:
            note: Note to categorize

        Returns:
            CategoryMatch with category, confidence, and matched keywords
        """
        content = f"{note.title}\n{note.content}".lower()
        best_match = CategoryMatch(
            category=self.DEFAULT_CATEGORY,
            confidence=0.0,
            matched_keywords=[],
        )

        for category, rules in self.CATEGORIES.items():
            score = 0.0
            matched = []

            # Check keywords
            keywords = rules.get("keywords", [])
            for kw in keywords:
                if kw.lower() in content:
                    score += 1
                    matched.append(kw)

            # Check patterns
            patterns = rules.get("patterns", [])
            for pattern in patterns:
                if re.search(pattern, content, re.IGNORECASE):
                    score += 2  # Patterns worth more
                    matched.append(f"pattern:{pattern[:20]}")

            # Normalize score
            max_possible = len(keywords) + (len(patterns) * 2)
            if max_possible > 0:
                confidence = min(score / max_possible, 1.0)
            else:
                confidence = 0.0

            # Boost confidence if multiple matches
            if len(matched) >= 3:
                confidence = min(confidence * 1.5, 1.0)

            if confidence > best_match.confidence:
                best_match = CategoryMatch(
                    category=category,
                    confidence=confidence,
                    matched_keywords=matched,
                )

        # If confidence too low, keep as Inbox
        if best_match.confidence < self.MIN_CONFIDENCE:
            return CategoryMatch(
                category=self.DEFAULT_CATEGORY,
                confidence=0.0,
                matched_keywords=[],
            )

        return best_match

    def should_archive(self, note: Note, days_old: int = 90) -> bool:
        """
        Determine if a note should be archived.

        Args:
            note: Note to check
            days_old: Age threshold in days

        Returns:
            True if note should be archived
        """
        import time

        age_seconds = time.time() - note.modified
        age_days = age_seconds / (24 * 60 * 60)

        # Archive if old and in completed category
        if note.category == "Tasks/Completed" and age_days > days_old:
            return True

        # Archive if very old and not favorited
        if age_days > (days_old * 2) and not note.favorite:
            return True

        return False

    def extract_tags(self, note: Note) -> list[str]:
        """
        Extract hashtags from note content.

        Args:
            note: Note to extract tags from

        Returns:
            List of tags (without #)
        """
        content = f"{note.title}\n{note.content}"
        tags = re.findall(r"#(\w+)", content)
        return list(set(tags))
