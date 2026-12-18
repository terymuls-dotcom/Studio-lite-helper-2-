#!/usr/bin/env python3
"""Patch the generated Flutter Android manifest for the opt-in overlay service."""
from pathlib import Path
import xml.etree.ElementTree as ET

manifest = Path("android/app/src/main/AndroidManifest.xml")
if not manifest.exists():
    raise SystemExit(f"Android manifest not found: {manifest}")

ET.register_namespace("android", "http://schemas.android.com/apk/res/android")
android = "{http://schemas.android.com/apk/res/android}"
tree = ET.parse(manifest)
root = tree.getroot()

permissions = {
    "android.permission.INTERNET",
    "android.permission.SYSTEM_ALERT_WINDOW",
    "android.permission.FOREGROUND_SERVICE",
    "android.permission.FOREGROUND_SERVICE_SPECIAL_USE",
}
for permission in permissions:
    if not any(node.get(android + "name") == permission for node in root.findall("uses-permission")):
        ET.SubElement(root, "uses-permission", {android + "name": permission})

application = root.find("application")
if application is None:
    raise SystemExit("Android manifest has no application element")

service_name = "flutter.overlay.window.flutter_overlay_window.OverlayService"
service = next((node for node in application.findall("service")
                if node.get(android + "name") == service_name), None)
if service is None:
    service = ET.SubElement(application, "service", {
        android + "name": service_name,
        android + "exported": "false",
        android + "foregroundServiceType": "specialUse",
    })
else:
    service.set(android + "exported", "false")
    service.set(android + "foregroundServiceType", "specialUse")

property_name = "android.app.PROPERTY_SPECIAL_USE_FGS_SUBTYPE"
if not any(node.get(android + "name") == property_name for node in service.findall("property")):
    ET.SubElement(service, "property", {
        android + "name": property_name,
        android + "value": "User-enabled draggable Studio Lite Helper shortcut",
    })

tree.write(manifest, encoding="utf-8", xml_declaration=True)
