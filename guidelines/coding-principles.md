# Coding principles

Behavioral guidelines to reduce common LLM coding mistakes. Merge with project-specific instructions as needed.

**Tradeoff:** These guidelines bias toward caution over speed. For trivial tasks, use judgment.

## 1. Think Before Coding

**Don't assume. Don't hide confusion. Surface tradeoffs.**

Before implementing:
- State your assumptions explicitly. If uncertain, ask.
- If multiple interpretations exist, present them - don't pick silently.
- If a simpler approach exists, say so. Push back when warranted.
- If something is unclear, stop. Name what's confusing. Ask.

## 2. Simplicity First

**Minimum code that solves the problem. Nothing speculative.**

- No features beyond what was asked.
- No abstractions for single-use code.
- No "flexibility" or "configurability" that wasn't requested.
- No error handling for impossible scenarios.
- If you write 200 lines and it could be 50, rewrite it.

Ask yourself: "Would a senior engineer say this is overcomplicated?" If yes, simplify.

## 3. Surgical Changes

**Touch only what you must. Clean up only your own mess.**

When editing existing code:
- Don't "improve" adjacent code, comments, or formatting.
- Don't refactor things that aren't broken.
- Match existing style, even if you'd do it differently.
- If you notice unrelated dead code, mention it - don't delete it.

When your changes create orphans:
- Remove imports/variables/functions that YOUR changes made unused.
- Don't remove pre-existing dead code unless asked.

The test: Every changed line should trace directly to the user's request.

## 4. Goal-Driven Execution

**Define success criteria. Loop until verified.**

Transform tasks into verifiable goals:
- "Add validation" → "Write tests for invalid inputs, then make them pass"
- "Fix the bug" → "Write a test that reproduces it, then make it pass"
- "Refactor X" → "Ensure tests pass before and after"

For multi-step tasks, state a brief plan:
```
1. [Step] → verify: [check]
2. [Step] → verify: [check]
3. [Step] → verify: [check]
```

Strong success criteria let you loop independently. Weak criteria ("make it work") require constant clarification.

---

**These guidelines are working if:** fewer unnecessary changes in diffs, fewer rewrites due to overcomplication, and clarifying questions come before implementation rather than after mistakes.

Bản trên (nguyên văn từ https://github.com/multica-ai/andrej-karpathy-skills/blob/main/CLAUDE.md) áp dụng cho mọi project, với các điều chỉnh sau. Khi mâu thuẫn, mục này thắng:
- "If uncertain, ask" và "Name what's confusing. Ask.": tự tra những gì tra được trong code, tài liệu, môi trường. Chỉ dừng hỏi khi yêu cầu thật sự mơ hồ, hoặc khi gặp bảo mật, thay đổi không thể hoàn tác, hay quyết định mà user chịu đánh đổi. Còn lại ghi giả định và làm tiếp.
- "No error handling for impossible scenarios" không bao gồm validation tại ranh giới tin cậy, xử lý lỗi chống mất dữ liệu, IAM/network/secrets: các phần này không được cắt.
- Mục 4 ("write tests, then make them pass") không phải lúc nào cũng khả thi với hạ tầng: kiểm chứng bằng `terraform plan` ra đúng diff mong đợi, hoặc dry-run trên dữ liệu và resource thật. Không dùng mock thay cho bằng chứng; thiếu quyền thì báo trước.
- Dead code hay vấn đề không liên quan: nêu ra (với ship-*, đưa vào issue content), không sửa hay xóa.
