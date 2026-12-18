# .github/policies/root-lock.rego
# OPA Policy: CLD-01 Root Lock Compliance
# Integrated with DSO-03 policy gate for graduated enforcement
# 2026 best practice: explicit enforcement level handling, no wildcard rules

package policy

# Root lock compliance check
# Expects input.scans with Prowler SARIF results
# Expects input.github with context

default violations = []
default result = "pass"
default annotations = []

violations := findings {
  findings := [finding |
    scan := input.scans[_]
    result := scan.runs[_].results[_]
    rule := scan.runs[_].tool.driver.rules[_]
    result.ruleId == rule.id
    rule.id == "cis_1_1" or rule.id == "cis_1_2" or rule.id == "cis_1_3" or rule.id == "cis_1_4"
    result.level == "error"
    finding := {
      "check_id": rule.id,
      "title": rule.shortDescription.text,
      "message": result.message.text,
      "level": result.level,
      "locations": result.locations,
      "annotations": [annotation |
        loc := result.locations[_]
        annotation := {
          "path": loc.physicalLocation.artifactLocation.uri,
          "start_line": loc.physicalLocation.region.startLine,
          "end_line": loc.physicalLocation.region.endLine,
          "annotation_level": "failure",
          "message": sprintf("CLD-01 Root Lock: %s - %s", [rule.id, result.message.text])
        }
      ]
    }
  ]
}

result := "fail" {
  count(violations) > 0
  input.enforcement_level != "warn"
}

result := "warn" {
  count(violations) > 0
  input.enforcement_level == "warn"
}

annotations := [a |
  v := violations[_]
  a := v.annotations[_]
]
