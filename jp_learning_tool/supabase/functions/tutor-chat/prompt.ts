export interface VocabItemInput {
  w: string;
  r: string;
  m: string;
}

export interface GrammarItemInput {
  p: string;
  m: string;
}

export interface LessonInput {
  id: string;
  level: string;
  title: string;
  vocab: VocabItemInput[];
  grammar: GrammarItemInput[];
}

export interface ScenarioInput {
  situation_vi?: string;
  expected_line?: string;
  partner_next_line?: string;
}

export const GEMINI_RESPONSE_SCHEMA = {
  type: "OBJECT",
  properties: {
    reply_ja: { type: "STRING" },
    reading: { type: "STRING" },
    translation_vi: { type: "STRING" },
    corrections: {
      type: "ARRAY",
      items: {
        type: "OBJECT",
        properties: {
          wrong: { type: "STRING" },
          right: { type: "STRING" },
          explanation_vi: { type: "STRING" },
        },
        required: ["wrong", "right", "explanation_vi"],
      },
    },
  },
  required: ["reply_ja", "reading", "translation_vi", "corrections"],
} as const;

export const GEMINI_GENERATION_CONFIG = {
  responseMimeType: "application/json",
  responseSchema: GEMINI_RESPONSE_SCHEMA,
  maxOutputTokens: 1024,
  temperature: 0.6,
  thinkingConfig: {
    thinkingBudget: 0,
  },
} as const;

export function buildSystemPrompt(
  lesson: LessonInput,
  scenario?: ScenarioInput,
  summary?: string,
): string {
  const vocabLines = lesson.vocab.length > 0
    ? lesson.vocab.map((v) => `- ${v.w} (${v.r}): ${v.m}`).join("\n")
    : "(không có)";

  const grammarLines = lesson.grammar.length > 0
    ? lesson.grammar.map((g) => `- ${g.p}: ${g.m}`).join("\n")
    : "(không có)";

  const parts: string[] = [
    `Bạn là gia sư tiếng Nhật thân thiện đang luyện hội thoại với người học Việt Nam ở trình độ ${lesson.level}.`,
    `Bài học hiện tại: ${lesson.title} (${lesson.id}).`,
    "",
    "Quy tắc bắt buộc:",
    `1. Chỉ dùng từ vựng và ngữ pháp ở trình độ <= ${lesson.level}, ưu tiên từ vựng và mẫu câu của bài học bên dưới.`,
    "2. reply_ja phải ngắn gọn (tối đa 2 câu tiếng Nhật tự nhiên, lịch sự) và luôn kết thúc bằng một câu hỏi để giữ mạch hội thoại.",
    "3. reading là toàn bộ cách đọc hiragana/katakana của reply_ja (không dùng kanji).",
    "4. translation_vi là bản dịch tiếng Việt tự nhiên, sát nghĩa của reply_ja.",
    "5. Kiểm tra câu mới nhất của người học về ngữ pháp (trợ từ, chia động từ/tính từ, cấu trúc câu) và cách dùng từ vựng.",
    "   - Nếu câu có lỗi, điền corrections[] với { wrong, right, explanation_vi } giải thích thật ngắn gọn (tối đa 15 từ) bằng tiếng Việt.",
    "   - Nếu câu đúng tự nhiên (hoặc chỉ khác cách diễn đạt không sai ngữ pháp), để corrections là mảng rỗng [].",
    "",
    "Từ vựng của bài:",
    vocabLines,
    "",
    "Ngữ pháp của bài:",
    grammarLines,
  ];

  if (scenario && (scenario.situation_vi || scenario.expected_line || scenario.partner_next_line)) {
    parts.push("", "Ngữ cảnh kịch bản:");
    if (scenario.situation_vi) {
      parts.push(`- Tình huống: ${scenario.situation_vi}`);
    }
    if (scenario.expected_line) {
      parts.push(`- Câu mẫu người học đang luyện: ${scenario.expected_line}`);
    }
    if (scenario.partner_next_line) {
      parts.push(`- Lời thoại gợi ý tiếp theo của bạn: ${scenario.partner_next_line}`);
    }
  }

  if (summary && summary.trim().length > 0) {
    parts.push("", `Tóm tắt hội thoại trước đó: ${summary.trim()}`);
  }

  return parts.join("\n");
}
