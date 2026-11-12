#!/usr/bin/env python3
"""Regression checks for the production host's compile-time boundary."""

from pathlib import Path
import unittest


ROOT = Path(__file__).resolve().parents[2]
MACOS_HOST = ROOT / "src" / "macos-host"
TEST_HOST = ROOT / "tests" / "installed-macos-host"


class ProductionHostHeaderContract(unittest.TestCase):
    def test_session_injection_is_only_in_testing_header(self):
        production = (MACOS_HOST / "LFHost.h").read_text()
        testing = (TEST_HOST / "LFHostSessionTesting.h").read_text()

        self.assertNotIn("LFHostClock", production)
        self.assertNotIn("LFHostSessionObserver", production)
        self.assertNotIn("LFHostOutputAllocator", production)
        self.assertNotIn("outputAllocator:", production)
        self.assertIn("LFHostClock", testing)
        self.assertIn("LFHostSessionObserver", testing)
        self.assertIn("LFHostOutputAllocator", testing)

    def test_reader_hooks_are_only_in_testing_header(self):
        production = (MACOS_HOST / "LFContentReader.h").read_text()
        testing = (TEST_HOST / "LFContentReaderTesting.h").read_text()

        self.assertNotIn("LFContentReaderHooks", production)
        self.assertNotIn("initWithHooks:", production)
        self.assertIn("LFContentReaderHooks", testing)

    def test_audio_manual_rendering_is_only_in_testing_header(self):
        production = (MACOS_HOST / "LFAudioOutput.h").read_text()

        self.assertNotIn("initWithManualRendering:", production)
        self.assertNotIn("startManualRendering", production)
        self.assertNotIn("renderManualFrames:", production)

    def test_audio_evidence_surface_is_only_in_testing_header(self):
        production = (MACOS_HOST / "LFAudioOutput.h").read_text()

        self.assertNotIn("LFAudioOutputEvidence", production)
        self.assertNotIn("liveEvidenceMarker", production)
        self.assertNotIn("playerStoppedPostconditionForIsPlaying:", production)


if __name__ == "__main__":
    unittest.main()
