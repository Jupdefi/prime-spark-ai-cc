"""Tests for Curator agent."""

import pytest
from unittest.mock import AsyncMock, patch, MagicMock

# Direct import to avoid edge module dependency (numpy)
import sys
sys.path.insert(0, "/home/jup/prime-spark-ai/src")
from agents.curator.agent import CuratorAgent, CuratorConfig
from agents.curator.categorizer import NoteCategorizer, CategoryRule


class TestNoteCategorizer:
    """Test NoteCategorizer logic."""

    @pytest.fixture
    def categorizer(self):
        return NoteCategorizer()

    def test_categorize_technical(self, categorizer):
        """Test categorizing technical content."""
        title = "API refactor ideas"
        content = "Need to refactor the authentication module and add new endpoints"

        category = categorizer.categorize(title, content)

        assert category == "Ideas/Technical"

    def test_categorize_task(self, categorizer):
        """Test categorizing task content."""
        title = "Weekly todos"
        content = """
        - [ ] Review PR #123
        - [ ] Update documentation
        - [ ] TODO: fix the bug in auth
        """

        category = categorizer.categorize(title, content)

        assert category == "Tasks/Active"

    def test_categorize_with_code(self, categorizer):
        """Test categorizing content with code snippets."""
        title = "Python snippet"
        content = """
        Here's how to do it:
        ```python
        def my_function():
            return "Hello"
        ```
        """

        category = categorizer.categorize(title, content)

        assert "Technical" in category

    def test_categorize_links(self, categorizer):
        """Test categorizing link-heavy content."""
        title = "Resources"
        content = """
        Check out:
        - https://example.com/docs
        - https://github.com/project
        """

        category = categorizer.categorize(title, content)

        assert category == "Reference/Links"

    def test_categorize_default(self, categorizer):
        """Test default category for unmatched content."""
        title = "Random thoughts"
        content = "Just some random stuff"

        category = categorizer.categorize(title, content)

        # Should return default when no strong matches
        assert category in ["Inbox", "Ideas/Personal"]

    def test_suggest_categories(self, categorizer):
        """Test getting multiple category suggestions."""
        title = "Project API documentation"
        content = "Technical docs for the API endpoints"

        suggestions = categorizer.suggest_categories(title, content, limit=3)

        assert len(suggestions) <= 3
        assert all(isinstance(s, tuple) and len(s) == 2 for s in suggestions)

    def test_custom_rule(self, categorizer):
        """Test adding custom categorization rule."""
        custom_rule = CategoryRule(
            category="Custom/Category",
            keywords=["special", "custom"],
            weight=10,
        )
        categorizer.add_rule(custom_rule)

        title = "Special note"
        content = "This is a custom special note"

        category = categorizer.categorize(title, content)

        assert category == "Custom/Category"


class TestCuratorAgent:
    """Test CuratorAgent methods."""

    @pytest.fixture
    def config(self):
        return CuratorConfig(
            nc_url="http://test.local",
            nc_user="test",
            nc_password="test123",
            bot_secret="a" * 64,
            auto_categorize=True,
        )

    @pytest.fixture
    def agent(self, config):
        return CuratorAgent(config)

    def test_agent_init(self, agent):
        """Test agent initialization."""
        assert agent.name == "curator"
        assert agent.categorizer is not None

    @pytest.mark.asyncio
    async def test_handle_categorize_command(self, agent):
        """Test handling categorize command."""
        # Mock the categorize method
        with patch.object(agent, "categorize_inbox_notes", new_callable=AsyncMock) as mock_cat:
            mock_cat.return_value = [
                {"note_id": 1, "title": "Test", "old_category": "Inbox", "new_category": "Ideas/Technical"}
            ]

            response = await agent.handle_talk_message("room", "jup", "categorize notes")

            assert "Categorized 1 notes" in response
            mock_cat.assert_called_once()

    @pytest.mark.asyncio
    async def test_handle_search_command(self, agent):
        """Test handling search command."""
        with patch.object(agent, "surface_relevant_notes", new_callable=AsyncMock) as mock_search:
            mock_search.return_value = [
                {"id": 1, "title": "Found Note", "category": "Ideas", "content": "..."}
            ]

            response = await agent.handle_talk_message("room", "jup", "find python")

            assert "Found 1 relevant notes" in response
            mock_search.assert_called_once_with("python")

    @pytest.mark.asyncio
    async def test_handle_help_command(self, agent):
        """Test handling help command."""
        response = await agent.handle_talk_message("room", "jup", "help")

        assert "Curator Commands" in response
        assert "categorize" in response
        assert "summary" in response
        assert "find" in response

    @pytest.mark.asyncio
    async def test_handle_unknown_command(self, agent):
        """Test handling unknown command."""
        response = await agent.handle_talk_message("room", "jup", "unknown thing")

        assert "I can help with" in response
