import Foundation

/// Example natural British alternatives from the product plan, shown in My English
/// before the learner has corrections of their own.
public enum NaturalEnglishExamples {
    public static let all: [SavedExpression] = [
        SavedExpression(original: "I have a doubt.", alternative: "I've got a question.",
                        explanation: "\"Doubt\" suggests you don't believe something. For asking, use \"question\"."),
        SavedExpression(original: "I was in an assumption that…", alternative: "I was under the impression that…",
                        explanation: "The fixed phrase is \"under the impression\"."),
        SavedExpression(original: "I will check and tell you.", alternative: "I'll have a look and get back to you.",
                        explanation: "A friendly, natural way to promise a reply at work."),
        SavedExpression(original: "We discussed about the issue.", alternative: "We discussed the issue.",
                        explanation: "\"Discuss\" takes a direct object, so no \"about\"."),
    ]
}
