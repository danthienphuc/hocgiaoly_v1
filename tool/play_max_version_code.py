#!/usr/bin/env python3
"""In ra versionCode CAO NHẤT từng được tải lên Google Play cho một package (theo eco-system/tools).

Dùng edits.bundles.list — trả về MỌI bundle đã tải lên (kể cả bản nháp, đã bị thay thế), nên đáng tin hơn
truy vấn theo track. Chỉ đọc: mở một "edit" rồi xoá đi, không thay đổi gì trên Play.

Cách dùng:
    python3 tool/play_max_version_code.py [package] [json_key]

    package  mặc định com.csavietnam.hocgiaoly
    json_key mặc định $PLAY_JSON_KEY hoặc ~/.secrets/eco-play-service-account.json
             (cùng tài khoản nhà phát triển CSA Việt Nam với các app eco-system)

Mã thoát: 0 = in ra số (0 nếu chưa có bundle) · 3 = app chưa có trên Play hoặc service account chưa được cấp quyền
cho app này · 4 = lỗi khác (mạng, khoá sai). Cần: pip install google-api-python-client google-auth
"""
import os
import sys

DEFAULT_PACKAGE = "com.csavietnam.hocgiaoly"
SCOPES = ["https://www.googleapis.com/auth/androidpublisher"]


def main() -> int:
    package = sys.argv[1] if len(sys.argv) > 1 else DEFAULT_PACKAGE
    json_key = (
        sys.argv[2]
        if len(sys.argv) > 2
        else os.environ.get("PLAY_JSON_KEY") or os.path.expanduser("~/.secrets/eco-play-service-account.json")
    )
    try:
        from google.oauth2 import service_account
        from googleapiclient.discovery import build
        from googleapiclient.errors import HttpError
    except ImportError:
        print("Thiếu thư viện: pip install google-api-python-client google-auth", file=sys.stderr)
        return 4

    try:
        creds = service_account.Credentials.from_service_account_file(json_key, scopes=SCOPES)
        service = build("androidpublisher", "v3", credentials=creds, cache_discovery=False)
        edit = service.edits().insert(packageName=package, body={}).execute()
    except HttpError as e:
        if e.resp.status in (403, 404):
            print(f"{package}: chưa có trên Google Play, hoặc service account chưa được cấp quyền cho app này "
                  f"(HTTP {e.resp.status}).", file=sys.stderr)
            return 3
        print(f"Lỗi Google Play API: {e}", file=sys.stderr)
        return 4
    except Exception as e:  # mạng, khoá hỏng…
        print(f"Lỗi: {e}", file=sys.stderr)
        return 4

    edit_id = edit["id"]
    try:
        resp = service.edits().bundles().list(packageName=package, editId=edit_id).execute()
        codes = [b.get("versionCode", 0) for b in resp.get("bundles", [])]
        print(max(codes) if codes else 0)
    finally:
        try:
            service.edits().delete(packageName=package, editId=edit_id).execute()
        except Exception:
            pass
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
