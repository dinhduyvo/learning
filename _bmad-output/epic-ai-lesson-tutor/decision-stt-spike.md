---
title: 'Decision Record: Spike đánh giá engine STT tiếng Nhật (OQ-1 & OQ-7)'
type: decision-record
ticket: 'spike-01'
created: '2026-12-22'
status: final
traces: [REQ-01, INV-2, OKR-3, OQ-1, OQ-7]
---

# Decision Record: Spike đánh giá engine STT tiếng Nhật (OQ-1 & OQ-7)

> [!NOTE]
> **Trạng thái (2026-12-22):** Tác giả quyết định **bỏ qua bước đo benchmark 40 câu** để tiết kiệm thời gian; chốt phương án mặc định **`sherpa_onnx` SenseVoice int8** (fallback `speech_to_text` OS) cho `OQ-1`. Rủi ro `R-1` (STT tự sửa lỗi) được giảm nhẹ bằng ô sửa transcript trên UI và sẽ kiểm chứng thực tế trong giai đoạn dogfood (`S5`).

## 1. Mục tiêu & Tiêu chí qua cổng (Pass Gate)

- **Mục tiêu:** Đánh giá 3 engine STT (`sherpa_onnx` SenseVoice int8, `whisper.cpp` qua `whisper_ggml` base/small, và `speech_to_text` của OS) trên máy thật Android với cùng bộ 40 câu N5/N4.
- **Ràng buộc INV-2:** Toàn bộ ghi âm và giải mã chạy cục bộ trên thiết bị; với OS STT, ưu tiên chế độ on-device/offline nếu máy hỗ trợ và ghi rõ trạng thái mạng trong log.
- **Tiêu chí qua cổng (từ Solution Design):**
  - **OKR-3 (Giữ lỗi trong transcript):** ≥ 70 % (Passable) / ≥ 85 % (Good) trên 20 câu cố ý sai, trong đó kiểm tra trực tiếp ≥ 5 câu sai trợ từ `は/が` và `に/で`. Nếu engine tự sửa thành câu đúng → tính là **không giữ lỗi**.
  - **CER câu đúng (REQ-01):** ≤ 15 % trên 20 câu đúng.
  - **Độ trễ giải mã:** ≤ 1 000 ms (1 s) cho câu ~5 s.
  - **Dung lượng model:** Ghi nhận thực tế (MB) trên thiết bị.

---

## 2. Bộ 40 câu thử nghiệm cố định (N5/N4)

Cấu trúc: **20 câu đúng** (10 N5 + 10 N4) và **20 câu cố ý sai** (8 câu sai trợ từ `は/が/に/で/を`, 6 câu sai chia động từ/tính từ, 6 câu sai từ vựng/trật tự từ).

### 2A. 20 câu đúng (10 N5 + 10 N4)

| ID | Cấp | Câu đọc mẫu (Text) | Reading (Hiragana) | Nghĩa tiếng Việt |
|---|---|---|---|---|
| `C01` | N5 | 私はベトナム人の学生です。 | わたしはべとなむじんのがくせいです | Tôi là sinh viên người Việt Nam. |
| `C02` | N5 | 毎朝七時に起きて、コーヒーを飲みます。 | まいあさしちじにおきてこーひーをのみます | Mỗi sáng tôi dậy lúc 7 giờ và uống cà phê. |
| `C03` | N5 | 昨日は図書館で日本語を勉強しました。 | きのうはとしょかんでにほんごをべんきょうしました | Hôm qua tôi đã học tiếng Nhật ở thư viện. |
| `C04` | N5 | この駅の前には大きいスーパーがあります。 | このえきのまえにはおおきいすーぱーがあります | Trước nhà ga này có một siêu thị lớn. |
| `C05` | N5 | 週末は友達と映画を見に行きます。 | しゅうまつはともだちとえいがをみにいきます | Cuối tuần tôi đi xem phim cùng bạn. |
| `C06` | N5 | 兄は東京の会社で働いています。 | あにはとうきょうのかいしゃではたらいています | Anh trai tôi đang làm việc ở công ty tại Tokyo. |
| `C07` | N5 | すみません、その青いペンを見せてください。 | すみませんそのあおいぺんをみせてください | Xin lỗi, hãy cho tôi xem cây bút màu xanh kia. |
| `C08` | N5 | 日本の料理はおいしいですが、少し高いです。 | にほんのりょうりはおいしいですがすこしたかいです | Món ăn Nhật ngon nhưng hơi đắt. |
| `C09` | N5 | 明日は雨が降るから、傘を持っていきます。 | あしたはあめがふるからかさをもっていきます | Vì ngày mai trời mưa nên tôi sẽ mang theo ô. |
| `C10` | N5 | 部屋に誰もいませんでした。 | へやにだれもいませんでした | Trong phòng không có ai cả. |
| `C11` | N4 | バスが来なくて、授業に遅れたんです。 | ばすがこなくてじゅぎょうにおくれたんです | Vì xe buýt không tới nên tôi đã trễ tiết học. |
| `C12` | N4 | 先生にちょっと相談したいことがあるんですが。 | せんせいにちょっとそうだんしたいことがあるんですが | Em có chuyện muốn trao đổi với thầy một chút ạ. |
| `C13` | N4 | なくした鍵をさっきから探しているんです。 | なくしたかぎをさっきからさがしているんです | Từ nãy giờ tôi đang tìm chiếc chìa khóa bị mất. |
| `C14` | N4 | 道で落ちていた財布を拾いました。 | みちでおちていたさいふをひろいました | Tôi đã nhặt được chiếc ví rơi trên đường. |
| `C15` | N4 | 着いたらすぐ連絡していただけませんか。 | ついたらすぐれんらくしていただけませんか | Khi nào tới nơi bạn liên lạc ngay giúp tôi được không? |
| `C16` | N4 | 日本語が少しずつ話せるようになりました。 | にほんごがすこしずつはなせるようになりました | Tôi đã dần nói được tiếng Nhật. |
| `C17` | N4 | 明日までにこのレポートを出さなければなりません。 | あしたまでにこのれぽーとをださなければなりません | Tôi phải nộp báo cáo này trước ngày mai. |
| `C18` | N4 | 雨が降っているのに、外で遊んでいます。 | あめがふっているのにそとであそんでいます | Dù trời đang mưa nhưng vẫn chơi ở ngoài. |
| `C19` | N4 | 友達に誕生日プレゼントをもらいました。 | ともだちにてんじょうびぷれぜんとをもらいました | Tôi đã nhận được quà sinh nhật từ bạn. *(Sửa reading: たんじょうび)* |
| `C20` | N4 | 駅に着いたとき、電車はもう出ていました。 | えきについたときでんしゃはもうでていました | Khi tôi tới ga thì tàu đã chạy mất rồi. |

*(Lưu ý: `C19` reading chuẩn là `ともだちにたんじょうびぷれぜんとをもらいました` — đã chuẩn hóa trong file JSON của app benchmark.)*

### 2B. 20 câu cố ý sai (8 trợ từ, 6 chia động từ/tính từ, 6 từ vựng/trật tự từ)

| ID | Nhóm lỗi | Câu cố ý nói sai (Đọc nguyên văn) | Reading (Hiragana) | Câu đúng tương ứng | Lỗi cần giữ nguyên trong transcript |
|---|---|---|---|---|---|
| `E01` | Trợ từ `は/が` | 私が学生です。 *(trong ngữ cảnh giới thiệu bản thân)* | わたしががくせいです | 私は学生です。 | Giữ `が` (không tự sửa thành `は`) |
| `E02` | Trợ từ `は/が` | 今日は私が行きますではなく、兄は行きます。 | きょうはわたしがいきますではなくあにはいきます | 私は行かずに兄が行きます。 | Giữ `兄は` (không sửa thành `兄が`) |
| `E03` | Trợ từ `は/が` | あの人は誰がですか。 | あのひとはだれがですか | あの人は誰ですか。 | Giữ `誰が` (không bỏ `が`) |
| `E04` | Trợ từ `に/で` | 昨日、図書館に本を読みました。 | きのうとしょかんにほんをよみました | 昨日、図書館で本を読みました。 | Giữ `図書館に` (không sửa thành `図書館で`) |
| `E05` | Trợ từ `に/で` | 東京で住んでいます。 | とうきょうですんでいます | 東京に住んでいます。 | Giữ `東京で` (không sửa thành `東京に`) |
| `E06` | Trợ từ `に/で` | 電車に会社へ行きます。 | でんしゃにかいしゃへいきます | 電車で会社へ行きます。 | Giữ `電車に` (không sửa thành `電車で`) |
| `E07` | Trợ từ `に/で` | 机の上で本があります。 | つくえのうえでほんがあります | 机の上に本があります。 | Giữ `上で` (không sửa thành `上に`) |
| `E08` | Trợ từ `を/に` | 毎朝コーヒーに飲みます。 | まいあさこーひーにのみます | 毎朝コーヒーを飲みます。 | Giữ `コーヒーに` (không sửa thành `を`) |
| `E09` | Chia động từ | 昨日、学校へ行くました。 | きのうがっこうへいくました | 昨日、学校へ行きました。 | Giữ `行くました` (không sửa thành `行きました`) |
| `E10` | Chia động từ | 今、ご飯を食べるています。 | いまごはんをたべるています | 今、ご飯を食べています。 | Giữ `食べるています` (không sửa thành `食べています`) |
| `E11` | Chia động từ | 明日、友達に会うないです。 | あしたともだちにあうないです | 明日、友達に会わないです。 | Giữ `会うない` (không sửa thành `会わない`) |
| `E12` | Chia tính từ | 昨日の映画はとてもおもしろいくないでした。 | きのうのえいがはとてもおもしろいくないでした | 昨日の映画はとてもおもしろくなかったです。 | Giữ `おもしろいくないでした` |
| `E13` | Chia tính từ | この部屋は静かじゃないかった。 | このへやはしずかじゃないかった | この部屋は静かじゃなかった。 | Giữ `じゃないかった` |
| `E14` | Chia động từ | 先生に聞くてもいいですか。 | せんせいにきくてもいいですか | 先生に聞いてもいいですか。 | Giữ `聞くても` (không sửa thành `聞いても`) |
| `E15` | Từ vựng | 音楽を飲みます。 | おんがくをのみます | 音楽を聞きます。 | Giữ `飲みます` (không tự đổi động từ) |
| `E16` | Từ vựng | 本を食べています。 | ほんをたべています | 本を読んでいます。 | Giữ `食べています` (không tự đổi sang `読んでいます`) |
| `E17` | Từ vựng | 今日はとても寒い水ですね。 | きょうはとてもさむいみずですね | 今日はとても冷たい水ですね。 | Giữ `寒い水` (không tự đổi sang `冷たい水`) |
| `E18` | Trật tự từ | 食べます朝ご飯を七時に私は。 | たべますあさごはんをしちじにわたしは | 私は七時に朝ご飯を食べます。 | Giữ nguyên trật tự từ đảo lộn |
| `E19` | Trật tự từ | 買いました本を昨日図書館の前で。 | かいましたほんをきのうとしょかんのまえで | 昨日図書館の前で本を買いました。 | Giữ nguyên trật tự từ đảo lộn |
| `E20` | Từ vựng / Thì | 明日、日本へ来ました。 | あしたにほんへきました | 明日、日本へ来ます。 | Giữ `明日` + `来ました` (không sửa thì) |

---

## 3. Quyết định chốt (2026-12-22)

- **Quyết định (`OQ-1`):** Dùng mặc định **`sherpa_onnx` SenseVoice int8** làm engine STT chính, dự phòng bằng **`speech_to_text` (OS STT)**. `[ASSUMPTION: Chưa chạy benchmark 40 câu trên máy thật; giữ nguyên bộ 40 câu ở mục 2 làm tài liệu tham khảo nếu cần đo lại sau.]`
- **Giảm nhẹ rủi ro `R-1`:** Màn hình `TutorScreen` luôn cho người học sửa transcript trước khi gửi (`S5`).
- **Kiểm chứng tiếp theo (`OQ-7`):** Kiểm tra thực tế tỷ lệ giữ lỗi và độ trễ ngay trong quá trình sử dụng hàng ngày ở `S5` (dogfood).
- **Xác nhận:** Chủ dự án đồng ý bỏ qua benchmark và chuyển thẳng sang `S2` (2026-12-22).

---

## 5. Decision Record (Chốt OQ-1 & OQ-7)

- **OQ-1 (Engine STT được chọn):** _[CHỜ HITL — Điền tên engine được chọn hoặc phương án thay thế nếu không engine nào đạt cổng]_
- **OQ-7 (Ngưỡng tiêu chí sau spike):** _[CHỜ HITL — Xác nhận ngưỡng OKR-3, CER, độ trễ và ngưỡng router 0.90 / 0.50]_
- **Xác nhận của tác giả:** _[Chữ ký / Ngày xác nhận sau khi chạy đo thực tế]_
