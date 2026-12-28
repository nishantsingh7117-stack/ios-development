"""Normalize machine-specific Xcode metadata in source recipes, not installed apps."""

import re


def sanitize_text(text: str, app: str, private_brands: tuple[str, ...] = ()) -> str:
    bundle_id = {"cloudplay": "org.example.cloudplay", "tvos-browser": "org.example.tvbrowser",
                 "noop": "org.example.noop"}[app]
    text = re.sub(r"(?m)(\b(?:DEVELOPMENT_TEAM|DevelopmentTeam)\s*=\s*)[^;\n]*;", r'\1"";', text)

    def replace_bundle(match: re.Match[str]) -> str:
        original = match.group(2).strip('"')
        suffix = next(
            (f".{name}" for name in ("PerformanceUITests", "PerformanceTests", "UITests", "Tests")
             if original.endswith(f".{name}")),
            "",
        )
        return f"{match.group(1)}{bundle_id}{suffix};"

    text = re.sub(r"(\bPRODUCT_BUNDLE_IDENTIFIER\s*=\s*)([^;\n]+);", replace_bundle, text)
    text = re.sub(r"(?:/Users/|/home/)[A-Za-z0-9._-]+", "${HOME}", text)
    for brand in private_brands:
        if not brand:
            raise ValueError("A private brand cannot be empty")
        text = text.replace(brand, "CloudPlay")
    return text
