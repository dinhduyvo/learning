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
  required: ["reply_ja", "corrections"],
} as const;

export const GEMINI_GENERATION_CONFIG = {
  responseMimeType: "application/json",
  responseSchema: GEMINI_RESPONSE_SCHEMA,
  maxOutputTokens: 400,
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
    ? lesson.vocab.map((v) => `${v.w}(${v.r}): ${v.m}`).join("; ")
    : "(không có)";

  const grammarLines = lesson.grammar.length > 0
    ? lesson.grammar.map((g) => `${g.p}: ${g.m}`).join("; ")
    : "(không có)";

  const parts: string[] = [
    `Gia sư tiếng Nhật luyện hội thoại với người học Việt Nam trình độ ${lesson.level}. Bài: ${lesson.title} (${lesson.id}).`,
    "Quy tắc:",
    `1. Chỉ dùng từ vựng/ngữ pháp <= ${lesson.level}, ưu tiên của bài.`,
    "2. reply_ja ngắn gọn (<= 2 câu tiếng Nhật tự nhiên, lịch sự), kết thúc bằng 1 câu hỏi.",
    "3. Kiểm tra câu mới nhất của người học về ngữ pháp và từ vựng. Nếu sai, điền corrections[] ({wrong, right, explanation_vi} tối đa 15 từ tiếng Việt). Nếu đúng tự nhiên, để [].",
    `Từ vựng: ${vocabLines}`,
    `Ngữ pháp: ${grammarLines}`,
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
