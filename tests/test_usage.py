# SPDX-License-Identifier: AGPL-3.0-only
import io
import json
import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch

import read


class Usage(unittest.TestCase):
    @patch("read.subprocess.Popen")
    def test_weekly_can_be_secondary(self, start):
        limits = {
            "primary": {"windowDurationMins": 300, "usedPercent": 0},
            "secondary": {
                "windowDurationMins": 10080,
                "usedPercent": 42,
                "resetsAt": 1800000000,
            },
            "credits": {"balance": "1200.0"},
        }
        start.return_value.stdout = io.StringIO(
            '{}\n{"id":1}\n'
            + json.dumps({"id": 2, "result": {"rateLimits": limits}})
            + "\n"
        )
        d = read.codex()
        self.assertEqual(
            d["rows"][1], {"label": "Settimana", "pct": 42, "reset": 1800000000}
        )
        self.assertEqual(d["rows"][0]["pct"], 0)
        self.assertEqual(d["credits"], 1200)

    def test_claude_cache(self):
        with (
            tempfile.TemporaryDirectory() as folder,
            patch.object(read, "home", Path(folder)),
            patch("read.shutil.which", return_value="ccstatusline"),
            patch("read.run", side_effect=["Weekly: 42.0%", "{}", "Weekly: 42.0%"]),
        ):
            cache = Path(folder) / ".cache/ccstatusline"
            cache.mkdir(parents=True)
            sample = json.dumps(
                {
                    "weeklyUsage": 42,
                    "sessionUsage": 18,
                    "weeklyResetAt": "2027-01-01T00:00:00Z",
                }
            )
            (cache / "usage-a.json").write_text(sample)
            self.assertEqual(read.claude()["rows"][1]["reset"], 1798761600)
            (cache / "usage-b.json").write_text(sample)
            self.assertEqual(
                read.claude()["rows"],
                [{"label": "Settimana", "pct": 42, "reset": None}],
            )
