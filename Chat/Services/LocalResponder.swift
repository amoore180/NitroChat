//
//  LocalResponder.swift
//  Chat
//

import Foundation

enum LocalResponder {
    private static let greetings = [
        "Hey! 👋 Good to hear from you.",
        "Hi! How's your day going?",
        "Hey there! What's up?"
    ]
    private static let thanks = [
        "Anytime! 😊",
        "Of course!",
        "You're welcome!"
    ]
    private static let goodNews = [
        "That's amazing! 🎉",
        "Yes! Love that for you.",
        "Awesome news!"
    ]
    private static let questions = [
        "Good question — I'd say yes!",
        "Hmm, let me think… I'm not sure yet.",
        "Honestly? I think so.",
        "Let me check and get back to you."
    ]
    private static let photos = [
        "Love this photo! 📸",
        "Whoa, that looks great 😍",
        "Nice shot! Where was this taken?"
    ]
    private static let voiceNotes = [
        "Just listened to your voice note — sounds great! 🎧",
        "Haha I could hear you smiling in that one 😄",
        "Got your voice message, totally agree!",
        "Your voice notes always make my day 🙌"
    ]
    private static let general = [
        "Haha, totally 😄",
        "That's interesting — tell me more.",
        "Sounds good to me 👍",
        "Got it!",
        "Nice, what else is new?",
        "I was just thinking the same thing.",
        "Okay, I'm in!",
        "For real? That's wild.",
        "Love that idea ✨"
    ]

    static func reply(to prompt: String, name: String, avoiding previous: String?) -> String {
        if prompt == "[Photo]" {
            return pick(photos, avoiding: previous)
        }
        if prompt == "[Voice message]" {
            return pick(voiceNotes, avoiding: previous)
        }
        let words = Set(
            prompt.lowercased()
                .split { !$0.isLetter }
                .map(String.init)
        )
        if !words.isDisjoint(with: ["hi", "hello", "hey", "yo", "howdy", "sup"]) {
            return pick(greetings, avoiding: previous)
        }
        if !words.isDisjoint(with: ["thanks", "thank", "thx", "ty"]) {
            return pick(thanks, avoiding: previous)
        }
        if !words.isDisjoint(with: ["great", "awesome", "amazing", "yay", "congrats", "woohoo"]) {
            return pick(goodNews, avoiding: previous)
        }
        if prompt.contains("?") {
            return pick(questions, avoiding: previous)
        }
        return pick(general, avoiding: previous)
    }

    private static func pick(_ options: [String], avoiding previous: String?) -> String {
        let filtered = options.filter { $0 != previous }
        return filtered.randomElement() ?? options.randomElement() ?? "👍"
    }
}
