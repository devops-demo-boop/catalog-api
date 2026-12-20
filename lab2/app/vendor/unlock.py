"""Payment provider: unlocks the licensed refunds SDK during the image build.

Reads the licence from the SDK_LICENSE environment variable.
"""
import os
import sys
import zipfile

licence = os.environ.get("SDK_LICENSE", "").strip()
if not licence:
    sys.exit("unlock: SDK_LICENSE is empty, the refunds SDK stays locked")
zipfile.ZipFile("/app/vendor/refunds-sdk.zip").extractall("/opt/refunds", pwd=licence.encode())
print("unlock: refunds SDK", open("/opt/refunds/refunds_sdk/VERSION").read().strip())
