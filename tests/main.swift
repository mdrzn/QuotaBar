// SPDX-License-Identifier: AGPL-3.0-only
import Foundation

let limits: Providers.Object = [
  "primary": ["windowDurationMins": 300, "usedPercent": 0],
  "secondary": ["windowDurationMins": 10080, "usedPercent": 42, "resetsAt": 1800000000],
  "credits": ["balance": "1200.0"]
]
let parsed = try JSONSerialization.data(withJSONObject: limits)
let quota = Providers.parseCodex(Providers.object(parsed)!)!
precondition(quota.weekly?.pct == 42)
precondition(quota.weekly?.reset == 1800000000)
precondition(quota.rows[0].pct == 0 && quota.credits == 1200)
precondition(Providers.parseCodex([:]) == nil)
let sample: Providers.Object = [
  "weeklyUsage": 42.0, "sessionUsage": 18.0, "weeklyResetAt": "2027-01-01T00:00:00Z"
]
let hit = Providers.parseClaude(42, [(sample, 1)], plan: "")
precondition(hit.weekly?.reset == 1798761600)
precondition(hit.rows.count == 2)
let ambiguous = Providers.parseClaude(42, [(sample, 1), (sample, 2)], plan: "")
precondition(ambiguous.weekly?.reset == nil && ambiguous.rows.count == 1)
precondition(Providers.stamp("2027-01-01T00:00:00.123456+00:00") != nil)
print("QuotaBar · provider tests passed")
