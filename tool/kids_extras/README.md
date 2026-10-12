# Sinh `assets/content/kids_extras.json`

Nội dung chuẩn bị bí tích, từ điển từ khó, câu vè, lời nguyện… cho `lib/features/kids_extras/`.
Phần **nguyên văn** (xét mình phụ trương bài 31a, 5 ngón tay xưng tội bài 31c…) được trích và **đối chiếu** với văn bản giáo án;
phần tự soạn mang khoá `"status": "Bản nháp — cần GLV / cha xứ duyệt"`.

```bash
# 1) Trích văn bản .docx sang .txt (thư mục TEXT_DIR), ví dụ bằng cùng cách đọc zipfile như tool/extract_content.py
# 2) Trích bản xét mình theo tuổi từ giáo án cấp I
python3 -I tool/kids_extras/extract_examen.py "<TEXT_DIR>/GIÁO ÁN ĐẾN BÀN TIỆC THÁNH.txt" /tmp/examen.json
# 3) Sinh kids_extras.json (script kiểm tra mọi câu nguyên văn có trong tài liệu gốc)
python3 -I tool/kids_extras/gen_kids_extras.py "<TEXT_DIR>" /tmp/examen.json assets/content/kids_extras.json
```
