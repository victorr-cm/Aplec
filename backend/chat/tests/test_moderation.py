from django.test import TestCase

from chat.moderation import contains_banned_words, get_banned_words, sanitize_message


class ModerationTest(TestCase):
    def test_get_banned_words(self):
        words = get_banned_words()
        self.assertIsInstance(words, list)

    def test_contains_banned_words_positive(self):
        has_banned, found = contains_banned_words("Este mensaje es una mierda")
        self.assertTrue(has_banned)
        self.assertIn("mierda", found)

    def test_contains_banned_words_negative(self):
        has_banned, found = contains_banned_words("Este es un mensaje normal")
        self.assertFalse(has_banned)
        self.assertEqual(len(found), 0)

    def test_contains_banned_words_case_insensitive(self):
        has_banned, _found = contains_banned_words("MIERDA")
        self.assertTrue(has_banned)

    def test_contains_banned_words_word_boundary(self):
        has_banned, _found = contains_banned_words("maravilloso")
        self.assertFalse(has_banned)

    def test_sanitize_message(self):
        sanitized = sanitize_message("Este mensaje es una mierda")
        self.assertIn("******", sanitized)
        self.assertNotIn("mierda", sanitized)

    def test_sanitize_message_multiple_words(self):
        sanitized = sanitize_message("puta y puto son malos")
        self.assertNotIn("puta", sanitized)
        self.assertNotIn("puto", sanitized)
        self.assertIn("****", sanitized)

    def test_sanitize_message_no_banned_words(self):
        original = "Este es un mensaje limpio"
        sanitized = sanitize_message(original)
        self.assertEqual(original, sanitized)

    def test_contains_banned_words_all_settings_words(self):
        from django.conf import settings

        banned_words = getattr(settings, "CHAT_BANNED_WORDS", [])

        for word in banned_words:
            has_banned, found = contains_banned_words(f"Test {word} test")
            self.assertTrue(has_banned, f"Word '{word}' should be detected")
            self.assertIn(word, found, f"Word '{word}' should be in found list")
