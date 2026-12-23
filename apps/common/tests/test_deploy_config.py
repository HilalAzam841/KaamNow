"""The production files in deploy/ must agree with what the app needs."""

import re

from django.conf import settings

DEPLOY = settings.BASE_DIR / "deploy"


def test_links_sent_to_people_use_the_site_domain():
    """Each link setting falls back to a fixed address, so Docker Compose has to set all of them."""
    source = (settings.BASE_DIR / "config" / "settings.py").read_text(encoding="utf-8")
    compose = (DEPLOY / "docker-compose.yml").read_text(encoding="utf-8")
    links = re.findall(r'env\("(\w+_URL)", "https://app\.kaamnow\.pk', source)
    assert "TRIP_SHARE_URL" in links
    for name in links:
        # The web app routes after the "#".
        assert re.search(rf"^    {name}: https://\$\{{DOMAIN\}}/#/", compose, re.M), name


def test_website_may_use_the_microphone_for_voice_notes():
    policy = re.search(r'Permissions-Policy "([^"]+)"', (DEPLOY / "Caddyfile").read_text(encoding="utf-8")).group(1)
    assert "microphone=(self)" in policy and "geolocation=(self)" in policy
