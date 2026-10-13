// Hoa Thiêng — DỮ LIỆU MẪU cho "giáo xứ mẫu" (sinh tự động bởi tools/build_demo.mjs từ dev/seed.json + demo/du_lieu_mau.js — đừng sửa tay).
//
// ⚠️ CHỈ dùng cho một giáo xứ MẪU (người duyệt Google Play, buổi tập huấn giáo lý viên). KHÔNG BAO GIỜ dán vào giáo xứ thật.
// Cách dùng — trên một Google Sheet MỚI (tốt nhất của một tài khoản Google riêng cho giáo xứ mẫu):
//   1. Dán dist/HocGiaoLy.gs vào tệp mã thứ nhất + appsscript.json (như README_TRIEN_KHAI.md, bước 3).
//   2. Bấm dấu + cạnh "Tệp" → Tập lệnh, đặt tên DuLieuMau, dán TOÀN BỘ file này vào tệp mã THỨ HAI đó → Lưu.
//   3. Chạy caiDatLanDau() trước, rồi chạy napDuLieuMau(). Nhật ký thực thi in tài khoản GLV + PIN mẫu và mã lớp.
//   4. Triển khai Web App (Thực thi: Tôi · Ai có quyền: Bất kỳ ai), rồi chạy taoTrigger().
// napDuLieuMau() tự TỪ CHỐI (không ghi gì) nếu chưa chạy caiDatLanDau hoặc Sheet đã có dữ liệu (lớp, học sinh, điểm danh, GLV…).
// Mọi tên, số điện thoại, mã trong dữ liệu mẫu đều là GIẢ. Ngày được dời vào năm học hiện tại lúc nạp.

var DU_LIEU_MAU_ = {
  "anchor": "2026-10-13",
  "cauHinh": {
    "ten_xu": "Giáo xứ Thánh Giuse (mẫu)",
    "nam_hoc": "2026-2027",
    "ngay_bat_dau": "2026-09-06",
    "ngay_ket_thuc": "2027-05-30",
    "cha_xu": "Lm. Phêrô Nguyễn Văn Mẫu",
    "truong_ban": "Giuse Trần Văn Quản",
    "lien_he": "0900 000 000 (Ban Giáo lý — số giả)",
    "qr_cua_nha_tho": "TRUE",
    "phu_huynh_xem_diem": "TRUE"
  },
  "khoi": [
    { "ma_khoi": "XL", "ten_khoi": "Xưng Tội – Rước Lễ", "chuong_trinh": "hongAn", "level_id": "cap1", "bi_tich": "Rước Lễ Lần Đầu", "thu_tu": 1, "trang_thai": "mo" },
    { "ma_khoi": "TS", "ten_khoi": "Thêm Sức", "chuong_trinh": "hongAn", "level_id": "cap2", "bi_tich": "Thêm Sức", "thu_tu": 2, "trang_thai": "mo" }
  ],
  "lop": [
    { "ma_lop": "XL1A", "ten_lop": "Xưng Tội 1A", "ma_khoi": "XL", "level_id": "cap1", "lich_hoc": "CN 08:00-09:15", "phong": "Phòng 2", "ngay_bi_tich": "2027-05-16", "ma_doc": "H3K9PZ", "hien_ten_glv": true, "trang_thai": "mo" },
    { "ma_lop": "TS2A", "ten_lop": "Thêm Sức 2A", "ma_khoi": "TS", "level_id": "cap2", "lich_hoc": "CN 09:30-10:45", "phong": "Phòng 5", "ngay_bi_tich": "2027-05-23", "ma_doc": "K7M2QX", "hien_ten_glv": true, "trang_thai": "mo" },
    { "ma_lop": "TS2B", "ten_lop": "Thêm Sức 2B", "ma_khoi": "TS", "level_id": "cap2", "lich_hoc": "CN 09:30-10:45", "phong": "Phòng 6", "ngay_bi_tich": "2027-05-23", "ma_doc": "R4T8WD", "hien_ten_glv": false, "trang_thai": "mo" }
  ],
  "glv": [
    { "ma_glv": "ADMIN1", "ten_thanh": "Giuse", "ho_ten": "Trần Văn Quản", "vai_tro": "admin", "lop": "", "dien_thoai": "0900000001", "pin": "202601" },
    { "ma_glv": "GLV01", "ten_thanh": "Maria", "ho_ten": "Nguyễn Thị Ngọc", "vai_tro": "glv", "lop": "TS2A", "dien_thoai": "0900000002", "pin": "246810" },
    { "ma_glv": "GLV02", "ten_thanh": "Phêrô", "ho_ten": "Lê Minh Hùng", "vai_tro": "glv", "lop": "TS2B,XL1A", "dien_thoai": "0900000003", "pin": "135790" }
  ],
  "hocSinh": [
    { "ma_hs": "HS0001", "ma_lop": "TS2A", "ten_thanh": "Maria", "ho_ten": "Nguyễn Thị An", "nam_sinh": "2015", "ma_qr": "SCHJ0", "ma_ca_nhan": "TABP5FP9V37E", "ph_ten": "Giuse Nguyễn Văn Bình", "ph_dt": "0912000001" },
    { "ma_hs": "HS0002", "ma_lop": "TS2A", "ten_thanh": "Phêrô", "ho_ten": "Trần Minh Bảo", "nam_sinh": "2015", "ma_qr": "HB8TP", "ma_ca_nhan": "EQA9BP5GD8H1", "ph_ten": "Anna Phạm Thị Cúc", "ph_dt": "0912000002" },
    { "ma_hs": "HS0003", "ma_lop": "TS2A", "ten_thanh": "Anna", "ho_ten": "Lê Ngọc Châu", "nam_sinh": "2015", "ma_qr": "PPS5K", "ma_ca_nhan": "9TGCWCVS1JWN", "ph_ten": "Phaolô Lê Văn Dũng", "ph_dt": "0912000003" },
    { "ma_hs": "HS0004", "ma_lop": "TS2A", "ten_thanh": "Giuse", "ho_ten": "Phạm Đức Duy", "nam_sinh": "2015", "ma_qr": "4JQSB", "ma_ca_nhan": "HQ31MRJJ225H", "ph_ten": "Maria Võ Thị Hoa", "ph_dt": "0912000004" },
    { "ma_hs": "HS0005", "ma_lop": "TS2A", "ten_thanh": "Têrêsa", "ho_ten": "Hoàng Thu Hà", "nam_sinh": "2015", "ma_qr": "R4XGD", "ma_ca_nhan": "5ACG7MJ3MSWQ", "ph_ten": "Gioan Hoàng Văn Lâm", "ph_dt": "0912000005" },
    { "ma_hs": "HS0006", "ma_lop": "TS2A", "ten_thanh": "Phaolô", "ho_ten": "Vũ Gia Huy", "nam_sinh": "2015", "ma_qr": "DA06Y", "ma_ca_nhan": "8NJRZE82V2XB", "ph_ten": "Têrêsa Đỗ Thị Mai", "ph_dt": "0912000006" },
    { "ma_hs": "HS0007", "ma_lop": "TS2A", "ten_thanh": "Cêcilia", "ho_ten": "Đỗ Mai Khanh", "nam_sinh": "2016", "ma_qr": "HH4V0", "ma_ca_nhan": "HBH3GAB9HNEA", "ph_ten": "Đaminh Đỗ Văn Nam", "ph_dt": "0912000007" },
    { "ma_hs": "HS0008", "ma_lop": "TS2A", "ten_thanh": "Đaminh", "ho_ten": "Bùi Quốc Khánh", "nam_sinh": "2015", "ma_qr": "NF6R1", "ma_ca_nhan": "9XW1Q19TEDES", "ph_ten": "Rosa Bùi Thị Oanh", "ph_dt": "0912000008" },
    { "ma_hs": "HS0009", "ma_lop": "TS2A", "ten_thanh": "Rosa", "ho_ten": "Đặng Bảo Ngọc", "nam_sinh": "2015", "ma_qr": "E4PPN", "ma_ca_nhan": "Q03FRVNNDSJH", "ph_ten": "Phêrô Đặng Văn Phúc", "ph_dt": "0912000009" },
    { "ma_hs": "HS0010", "ma_lop": "TS2A", "ten_thanh": "Gioan", "ho_ten": "Ngô Thành Phát", "nam_sinh": "2015", "ma_qr": "E9HTX", "ma_ca_nhan": "CVF3J4ABX8FP", "ph_ten": "Maria Ngô Thị Quyên", "ph_dt": "0912000010", "trang_thai": "chuyen" },
    { "ma_hs": "HS0011", "ma_lop": "TS2B", "ten_thanh": "Maria", "ho_ten": "Lý Thanh Tâm", "nam_sinh": "2015", "ma_qr": "3Y19Z", "ma_ca_nhan": "7ZXG8JEE4CB8", "ph_ten": "Giuse Lý Văn Sang", "ph_dt": "0912000011" },
    { "ma_hs": "HS0012", "ma_lop": "TS2B", "ten_thanh": "Antôn", "ho_ten": "Hồ Văn Tài", "nam_sinh": "2015", "ma_qr": "6AG08", "ma_ca_nhan": "429B4RKC2T76", "ph_ten": "Anna Hồ Thị Thu", "ph_dt": "0912000012" },
    { "ma_hs": "HS0013", "ma_lop": "TS2B", "ten_thanh": "Matta", "ho_ten": "Dương Kim Uyên", "nam_sinh": "2015", "ma_qr": "BFN8Z", "ma_ca_nhan": "NK41M5KJQH2A", "ph_ten": "Phaolô Dương Văn Út", "ph_dt": "0912000013" },
    { "ma_hs": "HS0014", "ma_lop": "TS2B", "ten_thanh": "Vinh Sơn", "ho_ten": "Trịnh Hoàng Việt", "nam_sinh": "2015", "ma_qr": "JWX1Y", "ma_ca_nhan": "5PX4DRQR0YBN", "ph_ten": "Maria Trịnh Thị Vân", "ph_dt": "0912000014" },
    { "ma_hs": "HS0015", "ma_lop": "TS2B", "ten_thanh": "Lucia", "ho_ten": "Mai Ngọc Xuân", "nam_sinh": "2015", "ma_qr": "ZQSEV", "ma_ca_nhan": "WN43BXVJZX0C", "ph_ten": "Gioan Mai Văn Xuyên", "ph_dt": "0912000015" },
    { "ma_hs": "HS0016", "ma_lop": "TS2B", "ten_thanh": "Phanxicô", "ho_ten": "Tạ Minh Quân", "nam_sinh": "2015", "ma_qr": "QDG9V", "ma_ca_nhan": "KXZXDYZ4FNSK", "ph_ten": "Têrêsa Tạ Thị Yến", "ph_dt": "0912000016" },
    { "ma_hs": "HS0017", "ma_lop": "TS2B", "ten_thanh": "Agnès", "ho_ten": "Châu Gia Linh", "nam_sinh": "2016", "ma_qr": "VKH5Z", "ma_ca_nhan": "3AYKYDKEW40S", "ph_ten": "Đaminh Châu Văn An", "ph_dt": "0912000017" },
    { "ma_hs": "HS0018", "ma_lop": "TS2B", "ten_thanh": "Micae", "ho_ten": "Lâm Tuấn Kiệt", "nam_sinh": "2015", "ma_qr": "J03B5", "ma_ca_nhan": "X4HF84ZVJ7B0", "ph_ten": "Rosa Lâm Thị Bé", "ph_dt": "0912000018" },
    { "ma_hs": "HS0019", "ma_lop": "XL1A", "ten_thanh": "Maria", "ho_ten": "Phan Bảo Anh", "nam_sinh": "2018", "ma_qr": "J5B33", "ma_ca_nhan": "99P4AA926TVA", "ph_ten": "Phêrô Phan Văn Cường", "ph_dt": "0912000019" },
    { "ma_hs": "HS0020", "ma_lop": "XL1A", "ten_thanh": "Giuse", "ho_ten": "Võ Minh Đức", "nam_sinh": "2018", "ma_qr": "1DW8S", "ma_ca_nhan": "MY1BPM3VYWWE", "ph_ten": "Anna Võ Thị Dung", "ph_dt": "0912000020" },
    { "ma_hs": "HS0021", "ma_lop": "XL1A", "ten_thanh": "Anna", "ho_ten": "Huỳnh Ngọc Diệp", "nam_sinh": "2018", "ma_qr": "M5ADH", "ma_ca_nhan": "NQNM1EE5FQV4", "ph_ten": "Phaolô Huỳnh Văn Em", "ph_dt": "0912000021" },
    { "ma_hs": "HS0022", "ma_lop": "XL1A", "ten_thanh": "Phêrô", "ho_ten": "Cao Gia Bảo", "nam_sinh": "2018", "ma_qr": "TE1S5", "ma_ca_nhan": "AJHNMNXHPBXE", "ph_ten": "Maria Cao Thị Gấm", "ph_dt": "0912000022" },
    { "ma_hs": "HS0023", "ma_lop": "XL1A", "ten_thanh": "Têrêsa", "ho_ten": "Trương Mỹ Hạnh", "nam_sinh": "2019", "ma_qr": "EE0DJ", "ma_ca_nhan": "XKFCM46Z5H12", "ph_ten": "Gioan Trương Văn Hải", "ph_dt": "0912000023" },
    { "ma_hs": "HS0024", "ma_lop": "XL1A", "ten_thanh": "Phaolô", "ho_ten": "Đinh Khôi Nguyên", "nam_sinh": "2018", "ma_qr": "GC719", "ma_ca_nhan": "SWQXZKNGKXVF", "ph_ten": "Têrêsa Đinh Thị Hằng", "ph_dt": "0912000024" },
    { "ma_hs": "HS0025", "ma_lop": "XL1A", "ten_thanh": "Isave", "ho_ten": "Kiều Thảo Vy", "nam_sinh": "2018", "ma_qr": "CJ8K9", "ma_ca_nhan": "YDXSDCK6TKMX", "ph_ten": "Đaminh Kiều Văn Ích", "ph_dt": "0912000025" }
  ],
  "lichNamHoc": [
    { "ngay": "2026-09-06", "loai": "hoc", "tieu_de": "Khai giảng năm học giáo lý", "pham_vi": "all", "bai": "", "ghi_chu": "Thánh Lễ khai giảng 7:30" },
    { "ngay": "2026-10-18", "loai": "hoc", "tieu_de": "Bài 6 — Chúa Thánh Thần", "pham_vi": "TS", "bai": "cap2_b06", "ghi_chu": "" },
    { "ngay": "2026-10-25", "loai": "han_nop", "tieu_de": "Nộp bản sao giấy Rửa Tội", "pham_vi": "TS2A", "bai": "", "ghi_chu": "Nộp cho GLV lớp" },
    { "ngay": "2026-11-01", "loai": "le_trong", "tieu_de": "Lễ Các Thánh Nam Nữ", "pham_vi": "all", "bai": "", "ghi_chu": "" },
    { "ngay": "2026-12-20", "loai": "nghi", "tieu_de": "Nghỉ học mừng Giáng Sinh", "pham_vi": "all", "bai": "", "ghi_chu": "Học lại 10/01" },
    { "ngay": "2027-01-10", "loai": "thi", "tieu_de": "Kiểm tra học kỳ I", "pham_vi": "all", "bai": "", "ghi_chu": "" },
    { "ngay": "2027-05-16", "loai": "bi_tich", "tieu_de": "Rước Lễ Lần Đầu", "pham_vi": "XL", "bai": "", "ghi_chu": "" },
    { "ngay": "2027-05-23", "loai": "bi_tich", "tieu_de": "Thêm Sức", "pham_vi": "TS", "bai": "", "ghi_chu": "" }
  ],
  "lichLe": [
    { "thu": "CN", "gio": "05:30", "ten": "Lễ sáng sớm", "doi_tuong": "", "dia_diem": "Nhà thờ chính", "trang_thai": "" },
    { "thu": "CN", "gio": "07:30", "ten": "Lễ thiếu nhi", "doi_tuong": "Thiếu nhi", "dia_diem": "Nhà thờ chính", "trang_thai": "" },
    { "thu": "CN", "gio": "17:30", "ten": "Lễ chiều Chúa Nhật", "doi_tuong": "", "dia_diem": "Nhà thờ chính", "trang_thai": "" },
    { "thu": "T7", "gio": "18:00", "ten": "Lễ vọng Chúa Nhật", "doi_tuong": "", "dia_diem": "Nhà thờ chính", "trang_thai": "" },
    { "thu": "T2", "gio": "05:00", "ten": "Lễ ngày thường", "doi_tuong": "", "dia_diem": "Nhà nguyện", "trang_thai": "" }
  ],
  "bangTin": [
    { "id": "bt001", "ngay": "2026-10-01", "het_han": "2026-10-31", "pham_vi": "all", "tieu_de": "Tháng Mân Côi", "noi_dung": "Mời các em cùng gia đình lần chuỗi Mân Côi mỗi tối trong tháng Mười.", "link": "", "anh": "", "ghim": true, "tac_gia": "ADMIN1", "trang_thai": "" },
    { "id": "bt002", "ngay": "2026-10-10", "het_han": "2026-10-26", "pham_vi": "TS", "tieu_de": "Họp phụ huynh khối Thêm Sức", "noi_dung": "Sau Thánh Lễ thiếu nhi Chúa Nhật 25/10 tại hội trường giáo xứ.", "link": "", "anh": "", "ghim": false, "tac_gia": "ADMIN1", "trang_thai": "" },
    { "id": "bt003", "ngay": "2026-08-15", "het_han": "2026-09-05", "pham_vi": "all", "tieu_de": "Đăng ký năm học mới", "noi_dung": "Đã hết hạn đăng ký.", "link": "", "anh": "", "ghim": false, "tac_gia": "ADMIN1", "trang_thai": "" }
  ],
  "yNguyen": [
    { "id": "yn001", "ma_lop": "TS2A", "ngay": "2026-10-11", "noi_dung": "Cầu cho các bạn trong lớp đang ốm mau khoẻ.", "het_han": "2026-10-31", "tac_gia": "GLV01", "trang_thai": "hien" }
  ],
  "taiNguyen": [
    { "id": "tn001", "bai": "cap2_b06", "loai": "youtube", "ma": "aBcDeFgHiJk", "tieu_de": "Chúa Thánh Thần là ai? (phim hoạt hình)", "lua_tuoi": "chungNhan", "duyet": true, "trang_thai": "" },
    { "id": "tn002", "bai": "cap2_b07", "loai": "youtube", "ma": "zYxWvUtSrQp", "tieu_de": "Chưa duyệt", "lua_tuoi": "chungNhan", "duyet": false, "trang_thai": "" }
  ],
  "giaoAn": [
    { "id": "ga001", "level_id": "cap2", "bai": "cap2_b06", "tieu_de": "Giáo án mẫu: Chúa Thánh Thần", "buoc_json": "{\"buoc\":[\"Khởi động\",\"Lời Chúa\",\"Giảng giải\",\"Sinh hoạt\",\"Cầu nguyện\"]}", "link": "", "tac_gia": "GLV02", "ngay": "2026-10-01", "chia_se": true, "duyet": true, "trang_thai": "" }
  ],
  "sinhHoat": [
    { "id": "sh001", "loai": "tro_choi", "ten": "Truyền tin", "lua_tuoi": "chungNhan", "chu_de": "Lắng nghe", "mo_ta": "Cả lớp ngồi vòng tròn, thì thầm một câu Lời Chúa…", "link": "", "tac_gia": "GLV02", "duyet": true, "trang_thai": "" }
  ],
  "diemDanh": [
    { "lop": "TS2A", "ngay": "2026-09-13", "buoi": "hoc", "glv": "GLV01", "tt": { "HS0001": "C", "HS0002": "C", "HS0003": "C", "HS0004": "C", "HS0005": "C", "HS0006": "C", "HS0007": "C", "HS0008": "T", "HS0009": "C", "HS0010": "C" } },
    { "lop": "TS2A", "ngay": "2026-09-20", "buoi": "hoc", "glv": "GLV01", "tt": { "HS0001": "C", "HS0002": "C", "HS0003": "P", "HS0004": "C", "HS0005": "C", "HS0006": "C", "HS0007": "C", "HS0008": "C", "HS0009": "C", "HS0010": "C" } },
    { "lop": "TS2A", "ngay": "2026-09-27", "buoi": "hoc", "glv": "GLV01", "tt": { "HS0001": "C", "HS0002": "V", "HS0003": "C", "HS0004": "C", "HS0005": "C", "HS0006": "V", "HS0007": "C", "HS0008": "C", "HS0009": "C" } },
    { "lop": "TS2A", "ngay": "2026-10-04", "buoi": "hoc", "glv": "GLV01", "tt": { "HS0001": "C", "HS0002": "C", "HS0003": "C", "HS0004": "T", "HS0005": "C", "HS0006": "V", "HS0007": "C", "HS0008": "C", "HS0009": "C" } },
    { "lop": "TS2A", "ngay": "2026-10-11", "buoi": "hoc", "glv": "GLV01", "tt": { "HS0001": "C", "HS0002": "C", "HS0003": "C", "HS0004": "C", "HS0005": "P", "HS0006": "V", "HS0007": "C", "HS0008": "C", "HS0009": "V" } },
    { "lop": "TS2A", "ngay": "2026-10-04", "buoi": "le", "glv": "GLV01", "tt": { "HS0001": "C", "HS0003": "C", "HS0007": "C" } },
    { "lop": "TS2A", "ngay": "2026-10-11", "buoi": "le", "glv": "GLV01", "tt": { "HS0001": "C", "HS0002": "C", "HS0003": "C", "HS0004": "V", "HS0005": "C", "HS0007": "C", "HS0009": "C" } },
    { "lop": "TS2B", "ngay": "2026-10-04", "buoi": "hoc", "glv": "GLV02", "tt": { "HS0011": "C", "HS0012": "C", "HS0013": "C", "HS0014": "V", "HS0015": "C", "HS0016": "C", "HS0017": "C", "HS0018": "C" } },
    { "lop": "TS2B", "ngay": "2026-10-11", "buoi": "hoc", "glv": "GLV02", "tt": { "HS0011": "C", "HS0012": "C", "HS0013": "P", "HS0014": "C", "HS0015": "C", "HS0016": "C", "HS0017": "C", "HS0018": "T" } },
    { "lop": "XL1A", "ngay": "2026-10-11", "buoi": "hoc", "glv": "GLV02", "tt": { "HS0019": "C", "HS0020": "C", "HS0021": "C", "HS0022": "V", "HS0023": "C", "HS0024": "C", "HS0025": "C" } }
  ],
  "diem": [
    { "lop": "TS2A", "glv": "GLV01", "loai": "mieng", "dot": "2026-10-04", "ngay": "2026-10-04", "diem": { "HS0001": "8", "HS0002": "9.5", "HS0003": "7", "HS0004": "6", "HS0005": "8.5", "HS0007": "10", "HS0008": "7.5", "HS0009": "9" } },
    { "lop": "TS2A", "glv": "GLV01", "loai": "15p", "dot": "2026-10-11", "ngay": "2026-10-11", "diem": { "HS0001": "9", "HS0002": "8", "HS0003": "6.5", "HS0006": "4" } },
    { "lop": "TS2A", "glv": "GLV01", "loai": "hanh_kiem", "dot": "HK1", "ngay": "2026-10-11", "diem": { "HS0001": "T" } },
    { "lop": "TS2B", "glv": "GLV02", "loai": "mieng", "dot": "2026-10-11", "ngay": "2026-10-11", "diem": { "HS0011": "8", "HS0012": "7" } }
  ],
  "gioHoa": [
    { "lop": "TS2A", "tuan": "2026-W40", "nguoi": "fam001", "counts": { "prayer": 6, "mass": 1 } },
    { "lop": "TS2A", "tuan": "2026-W41", "nguoi": "fam001", "counts": { "prayer": 5, "deed": 2 } },
    { "lop": "TS2A", "tuan": "2026-W41", "nguoi": "fam002", "counts": { "prayer": 3 } },
    { "lop": "TS2A", "tuan": "2026-W41", "nguoi": "fam003", "counts": { "rosary": 4, "mass": 1 } },
    { "lop": "TS2A", "tuan": "2026-W42", "nguoi": "fam004", "counts": { "prayer": 2, "sacrifice": 1 } },
    { "lop": "TS2A", "tuan": "2026-W42", "nguoi": "fam005", "counts": { "memorize": 1, "lesson": 2 } },
    { "lop": "TS2A", "tuan": "2026-W42", "nguoi": "fam006", "counts": { "prayer": 7 } },
    { "lop": "TS2B", "tuan": "2026-W41", "nguoi": "fam101", "counts": { "prayer": 4 } },
    { "lop": "TS2B", "tuan": "2026-W42", "nguoi": "fam102", "counts": { "mass": 1 } }
  ]
};

/**
 * du_lieu_mau.js — GIÁO XỨ MẪU: nạp dữ liệu mẫu (giống máy chủ mô phỏng dev/server.mjs) vào một Sheet MỚI.
 * Dùng cho người duyệt Google Play và buổi tập huấn giáo lý viên. KHÔNG BAO GIỜ dán vào giáo xứ thật.
 *
 * Dữ liệu nằm ở biến DU_LIEU_MAU_ (tools/build_demo.mjs sinh từ dev/seed.json, bỏ "_note" và "secrets").
 * PIN mẫu được băm bằng PEPPER của CHÍNH Sheet này (bí mật "-dev-only" của máy chủ mô phỏng không bao giờ được dùng).
 * Quy ước như src/: cấp cao nhất chỉ có `function` và `var` gán literal; hàm nội bộ kết thúc bằng `_`.
 */

/** Các tab phải còn TRỐNG thì mới được nạp (đúng như vừa chạy caiDatLanDau xong). */
var DEMO_EMPTY_TABS_ = ['Khoi', 'Lop', 'HocSinh', 'LichNamHoc', 'LichLe', 'BangTin', 'YNguyen', 'GiaoAn', 'SinhHoat', 'TaiNguyen',
  'DiemDanh', 'Diem', 'GioHoa'];

/**
 * Chạy TAY trong trình soạn thảo, SAU caiDatLanDau(): nạp giáo xứ mẫu (3 lớp, 3 GLV, 25 em, lịch, điểm danh, điểm…),
 * ngày được dời vào năm học hiện tại; dựng snapshot; in tài khoản/PIN mẫu và mã lớp ra Nhật ký thực thi.
 * Từ chối (không ghi gì) nếu chưa cài đặt hoặc Sheet đã có dữ liệu — để không bao giờ trộn dữ liệu giả vào giáo xứ thật.
 */
function napDuLieuMau() {
  beginRequest_();
  var seed = demoSeed_();
  var n;
  try {
    n = withLock_(function () {
      beginRequest_();
      var why = demoGuard_();
      if (why) throw new Error('CHƯA NẠP GÌ. ' + why);
      return demoWrite_(seed);
    });
  } catch (e) {
    Logger.log('⛔ ' + ((e && e.message) || e));
    throw e;
  }
  log_('canh_bao', 'napDuLieuMau', 'editor', 'Nạp dữ liệu MẪU: ' + n.lop + ' lớp, ' + n.glv + ' GLV, ' + n.hocSinh + ' em, ' +
    n.diemDanh + ' dòng điểm danh, ' + n.diem + ' dòng điểm, ' + n.gioHoa + ' dòng giỏ hoa');
  beginRequest_();
  var build = runBuild_(true);
  var lines = demoSummary_(seed, n, build);
  lines.forEach(function (l) { Logger.log(l); });
  return { counts: n, build: build, message: lines.join('\n') };
}

// ───────────────────────── Kiểm tra trước khi nạp ─────────────────────────

/** Lý do từ chối ('' = được nạp). Chỉ ĐỌC, không ghi gì. */
function demoGuard_() {
  var fresh = 'Dữ liệu mẫu chỉ nạp được vào một Google Sheet MỚI dành riêng cho giáo xứ mẫu, ngay sau khi chạy caiDatLanDau() — ' +
    'không bao giờ nạp vào giáo xứ thật.';
  if (!isSetup_()) return 'Sheet này chưa cài đặt (chưa có SECRET/PEPPER). Hãy chạy caiDatLanDau() trước, rồi chạy lại napDuLieuMau().';
  var ss = ss_();
  var missing = DEMO_EMPTY_TABS_.concat(['CauHinh', 'GLV']).filter(function (name) { return !ss.getSheetByName(name); });
  if (missing.length) return 'Thiếu tab ' + missing.join(', ') + '. Hãy chạy lại caiDatLanDau() trước.';
  var busy = [];
  DEMO_EMPTY_TABS_.forEach(function (name) {
    var k = readTab_(name).rows.length;
    if (k) busy.push(name + ': ' + k + ' dòng');
  });
  var others = readTab_('GLV').rows.filter(function (r) { return upper_(r.ma_glv) !== 'ADMIN1'; }).length;
  if (others) busy.push('GLV: ' + others + ' tài khoản ngoài ADMIN1');
  var ten = s_(cfg_().ten_xu);
  if (ten && ten !== demoDefaultName_() && !/\(mẫu\)/i.test(ten)) busy.push('CauHinh.ten_xu đã đặt là "' + clip_(ten, 60) + '"');
  if (busy.length) return 'Sheet này ĐÃ CÓ dữ liệu (' + busy.slice(0, 4).join('; ') + (busy.length > 4 ? '; …' : '') + '). ' + fresh;
  return '';
}

function demoDefaultName_() {
  for (var i = 0; i < CFG_DEFAULTS.length; i++) if (CFG_DEFAULTS[i][0] === 'ten_xu') return CFG_DEFAULTS[i][1];
  return '';
}

// ───────────────────────── Dời ngày vào năm học hiện tại ─────────────────────────

/** Số tuần từ ngày neo của dữ liệu mẫu đến hôm nay (giờ Việt Nam) — như weeksSinceAnchor() ở dev/seed.mjs. */
function demoWeeks_(anchor) {
  return Math.floor((ymdDays_(today_()) - ymdDays_(anchor)) / 7);
}

/** Bản SAO của v, mọi "yyyy-mm-dd" và tuần "yyyy-Www" dời đi `weeks` tuần (giữ nguyên thứ trong tuần) — như shiftSeed(). */
function demoShift_(v, weeks) {
  if (typeof v === 'string') {
    if (/^\d{4}-\d{2}-\d{2}$/.test(v)) return daysYmd_(ymdDays_(v) + weeks * 7);
    if (/^\d{4}-W\d{2}$/.test(v)) return isoWeek_(daysYmd_(isoWeekMonday_(v) + weeks * 7));
    return v;
  }
  if (Array.isArray(v)) return v.map(function (x) { return demoShift_(x, weeks); });
  if (v && typeof v === 'object') {
    var o = {};
    for (var k in v) if (v.hasOwnProperty(k)) o[k] = demoShift_(v[k], weeks);
    return o;
  }
  return v;
}

/** Dữ liệu mẫu đã dời ngày; nam_hoc tính lại theo ngay_bat_dau; tên xứ luôn có chữ "(mẫu)". */
function demoSeed_() {
  var s = demoShift_(DU_LIEU_MAU_, demoWeeks_(DU_LIEU_MAU_.anchor));
  var y = Number(s.cauHinh.ngay_bat_dau.substring(0, 4));
  s.cauHinh.nam_hoc = y + '-' + (y + 1);
  var ten = s_(s.cauHinh.ten_xu) || 'Giáo xứ';
  s.cauHinh.ten_xu = /\(mẫu\)/i.test(ten) ? ten : ten + ' (mẫu)';
  return s;
}

// ───────────────────────── Ghi (trong ScriptLock) ─────────────────────────

function demoCid_(n) {
  return 'seed' + ('000000000000' + n).slice(-12);
}

function demoTs_(ngay) {
  return Date.parse(ngay + 'T10:00:00+07:00');
}

/** Ghi mọi tab như seedGas() của máy chủ mô phỏng. Trả về số dòng đã ghi. */
function demoWrite_(seed) {
  var cfgTab = readTab_('CauHinh');
  Object.keys(seed.cauHinh).forEach(function (k) {
    var r = findRow_(cfgTab, ['khoa'], [k]);
    if (r) updateRow_('CauHinh', r._r, { gia_tri: seed.cauHinh[k] });
    else appendRows_('CauHinh', [{ khoa: k, gia_tri: seed.cauHinh[k] }]);
  });
  appendRows_('Khoi', seed.khoi);
  appendRows_('Lop', seed.lop);
  // GLV: PIN mẫu băm bằng PEPPER của Sheet này. ADMIN1 do caiDatLanDau tạo được ghi đè (PIN ngẫu nhiên cũ hết hiệu lực).
  var pepper = getProp_('PEPPER');
  var glvTab = readTab_('GLV');
  var addGlv = [];
  seed.glv.forEach(function (g) {
    var row = {};
    for (var k in g) if (g.hasOwnProperty(k) && k !== 'pin') row[k] = g[k];
    var salt = randomCode_(16);
    row.pin_salt = salt;
    row.pin_hash = hashPin_(salt, g.pin, pepper);
    row.khoa = false;
    row.trang_thai = 'hoat_dong';
    var ex = findRow_(glvTab, ['ma_glv'], [g.ma_glv]);
    if (ex) {
      row.epoch = (Number(ex.epoch) || 0) + 1;
      updateRow_('GLV', ex._r, row);
    } else {
      row.epoch = 0;
      addGlv.push(row);
    }
  });
  appendRows_('GLV', addGlv);
  appendRows_('HocSinh', seed.hocSinh.map(function (h) {
    var row = { trang_thai: 'hoc', ngay_vao: seed.cauHinh.ngay_bat_dau };
    for (var k in h) if (h.hasOwnProperty(k)) row[k] = h[k];
    return row;
  }));
  ['lichNamHoc:LichNamHoc', 'lichLe:LichLe', 'bangTin:BangTin', 'yNguyen:YNguyen', 'taiNguyen:TaiNguyen', 'giaoAn:GiaoAn',
    'sinhHoat:SinhHoat'].forEach(function (x) {
    var p = x.split(':');
    appendRows_(p[1], seed[p[0]]);
  });
  // Nhật ký chỉ-thêm (điểm danh, điểm, giỏ hoa): mỗi "buổi" một seq/cid như khi app gửi lô.
  var seq = seqNow_();
  var lastSeq = {};
  var dd = [];
  seed.diemDanh.forEach(function (s) {
    seq++;
    var ts = demoTs_(s.ngay);
    Object.keys(s.tt).forEach(function (hs) {
      dd.push({ seq: seq, ts: ts, cid: demoCid_(seq), ma_lop: s.lop, ngay: s.ngay, buoi: s.buoi, ma_hs: hs, tt: s.tt[hs], cach: 'tay',
        ma_glv: s.glv, ts_may: ts });
    });
    lastSeq[s.lop] = seq;
  });
  appendRows_('DiemDanh', dd);
  var di = [];
  seed.diem.forEach(function (s) {
    seq++;
    var ts = demoTs_(s.ngay);
    Object.keys(s.diem).forEach(function (hs) {
      di.push({ seq: seq, ts: ts, cid: demoCid_(seq), ma_lop: s.lop, ma_hs: hs, loai: s.loai, dot: s.dot, diem: s.diem[hs], ghi_chu: '',
        ma_glv: s.glv, ts_may: ts });
    });
    lastSeq[s.lop] = seq;
  });
  appendRows_('Diem', di);
  var gh = [];
  seed.gioHoa.forEach(function (s) {
    seq++;
    var ts = demoTs_(seed.anchor);
    Object.keys(s.counts).forEach(function (k) {
      gh.push({ seq: seq, ts: ts, cid: demoCid_(seq), ma_lop: s.lop, tuan: s.tuan, loai_hoa: k, so: s.counts[k], nguoi: s.nguoi });
    });
    lastSeq[s.lop] = seq;
  });
  appendRows_('GioHoa', gh);
  setProp_('SEQ', seq);
  Object.keys(lastSeq).forEach(function (lop) { bumpClassVer_(lop, lastSeq[lop]); });
  markDirty_('*');
  return {
    khoi: seed.khoi.length, lop: seed.lop.length, glv: seed.glv.length, hocSinh: seed.hocSinh.length, diemDanh: dd.length, diem: di.length,
    gioHoa: gh.length, seq: seq
  };
}

// ───────────────────────── Tóm tắt (Nhật ký thực thi) ─────────────────────────

function demoPad_(s, n) {
  s = String(s);
  while (s.length < n) s += ' ';
  return s;
}

function demoSummary_(seed, n, build) {
  var c = seed.cauHinh;
  var lines = [
    '✅ Đã nạp GIÁO XỨ MẪU vào Sheet "' + ss_().getName() + '" — CHỈ dùng cho người duyệt Google Play / tập huấn GLV, không phải giáo xứ thật.',
    'Giáo xứ: ' + c.ten_xu + ' · năm học ' + c.nam_hoc + ' (' + c.ngay_bat_dau + ' → ' + c.ngay_ket_thuc + ')',
    'Đã nạp: ' + n.khoi + ' khối, ' + n.lop + ' lớp, ' + n.glv + ' GLV, ' + n.hocSinh + ' em, ' + n.diemDanh + ' dòng điểm danh, ' +
      n.diem + ' dòng điểm, ' + n.gioHoa + ' dòng giỏ hoa.',
    'Tài khoản giáo lý viên (mã · PIN) — PIN ngẫu nhiên của ADMIN1 do caiDatLanDau in ra đã được thay bằng PIN mẫu:'
  ];
  seed.glv.forEach(function (g) {
    lines.push('   ' + demoPad_(g.ma_glv, 7) + ' ' + g.pin + '  ' + (s_(g.vai_tro).toLowerCase() === 'admin' ? 'admin — mọi lớp' : 'lớp ' + g.lop));
  });
  lines.push('Mã lớp cho phụ huynh / học sinh:');
  readTab_('Lop').rows.forEach(function (r) {
    lines.push('   ' + upper_(r.ma_lop) + '-' + (normDoc_(r.ma_doc) || '?') + '  (' + s_(r.ten_lop) + ')');
  });
  var h = seed.hocSinh[0];
  lines.push('Ví dụ mã cá nhân: ' + h.ma_ca_nhan + ' (' + h.ten_thanh + ' ' + h.ho_ten + ', lớp ' + h.ma_lop + ')');
  lines.push('Snapshot: ' + build);
  lines.push('Bước tiếp: Triển khai → Tùy chọn triển khai mới → Ứng dụng web (Thực thi: Tôi · Ai có quyền: Bất kỳ ai), rồi chạy taoTrigger().');
  return lines;
}
