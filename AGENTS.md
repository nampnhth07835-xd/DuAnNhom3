# Project Workflow Rules — DuAnNhom3 (L'Amour Dining)

Quy tắc này áp dụng tự động cho toàn bộ dự án `DuAnNhom3`.

## 1. Phong cách code (`ponytail`)
- Luôn chọn thay đổi nhỏ nhất nhưng giải quyết trọn vẹn vấn đề (đủ caller, DB/DAO, servlet, JSP và edge case).
- Trước khi sửa bất kỳ hàm/API nào, tìm toàn bộ nơi gọi (`Select-String` / `Grep`) rồi sửa một lần tại gốc dùng chung.
- Tái sử dụng tối đa helper, component, CSS và quy ước sẵn có trong dự án (`DBContext`, `MenuPicker`, `UxControls`, v.v.); không thêm abstraction, wrapper hay option thừa khi chưa được yêu cầu.
- Cuối mỗi câu trả lời kỹ thuật, luôn ghi ngắn gọn 1–2 dòng những phần đã bỏ qua / chưa kiểm tra và rủi ro cần lưu ý (nếu có).

## 2. Quy trình kỹ thuật (`superpowers` & `agent-skills`)
- **Tính năng mới / thay đổi lớn:** đọc `using-superpowers`, `brainstorming`, và `writing-plans` / `planning-and-task-breakdown` trước khi viết code.
- **Sửa lỗi / test hoặc build fail:** đọc `systematic-debugging` hoặc `debugging-and-error-recovery` để truy đúng nguyên nhân gốc trước khi sửa.
- **Đảm bảo chất lượng & kiểm chứng:** trước khi kết luận hoàn tất, đọc `verification-before-completion` và chạy lệnh kiểm tra thực tế (`mvn.cmd -q -DskipTests compile`, kiểm tra cú pháp JS nếu có Node); chỉ báo đạt những gì vừa chạy và quan sát trực tiếp.

## 3. Dùng thêm Agent từ `claude-code` MCP (`freeLLMAPI`) khi cần
- MCP server `claude-code` chạy qua proxy `freeLLMAPI` tại `http://127.0.0.1:31415` (cấu hình trong `C:\Users\Asus\.claude\settings.json`).
- **Luôn nên gọi thêm `claude-code` làm 1 agent phụ:** cần khảo sát codebase diện rộng, xử lý thêm 1 nhánh việc độc lập song song, review chéo độc lập (`code-reviewer` / `Plan` / `Explore` / `general-purpose`), hoặc chia tải lúc ngữ cảnh dài.
- **Cách gọi:** đọc schema `C:\Users\Asus\.gemini\antigravity\mcp\claude-code\Agent.json` (lần đầu trong phiên), sau đó gọi `call_mcp_tool(ServerName="claude-code", ToolName="Agent", Arguments={...})` với prompt đầy đủ đường dẫn file, mục tiêu và phạm vi cụ thể.
- **Nguyên tắc kiểm tra:** luôn đọc/kiểm chứng lại các file `claude-code` agent đã sửa hoặc phát hiện trước khi báo cho người dùng. Nếu proxy `127.0.0.1:31415` chưa bật hoặc `claude-code` lỗi kết nối, báo rõ cho người dùng biết.
