import Foundation

enum Strings {
    static let home = String(localized: "nav.home", defaultValue: "Home", bundle: .module)
    static let messages = String(localized: "nav.messages", defaultValue: "Messages", bundle: .module)
    static let help = String(localized: "nav.help", defaultValue: "Help", bundle: .module)
    static let close = String(localized: "action.close", defaultValue: "Close", bundle: .module)
    static let now = String(localized: "time.now", defaultValue: "now", bundle: .module)
    static let sentAnAttachment = String(localized: "preview.attachment", defaultValue: "Sent an attachment", bundle: .module)
    static let openConversation = String(localized: "notification.open", defaultValue: "Opens the conversation", bundle: .module)
    static let back = String(localized: "action.back", defaultValue: "Back", bundle: .module)
    static let retry = String(localized: "action.retry", defaultValue: "Try again", bundle: .module)
    static let send = String(localized: "action.send", defaultValue: "Send", bundle: .module)
    static let attach = String(localized: "action.attach", defaultValue: "Attach", bundle: .module)
    static let photos = String(localized: "action.photos", defaultValue: "Photo Library", bundle: .module)
    static let files = String(localized: "action.files", defaultValue: "Files", bundle: .module)
    static let remove = String(localized: "action.remove", defaultValue: "Remove", bundle: .module)
    static let sendUsAMessage = String(localized: "home.send_message", defaultValue: "Send us a message", bundle: .module)
    static let recentMessage = String(localized: "home.recent_message", defaultValue: "Recent message", bundle: .module)
    static let searchForHelp = String(localized: "help.search", defaultValue: "Search for help", bundle: .module)
    static let noResults = String(localized: "help.no_results", defaultValue: "No articles match your search.", bundle: .module)
    static let noArticles = String(localized: "help.empty", defaultValue: "There are no articles yet.", bundle: .module)
    static let noConversations = String(localized: "messages.empty.title", defaultValue: "No messages", bundle: .module)
    static let noConversationsDetail = String(localized: "messages.empty.detail", defaultValue: "Messages from the team will show up here.", bundle: .module)
    static let messagePlaceholder = String(localized: "composer.placeholder", defaultValue: "Message…", bundle: .module)
    static let askUsAnything = String(localized: "chat.empty.title", defaultValue: "Ask us anything", bundle: .module)
    static let wellReply = String(localized: "chat.empty.detail", defaultValue: "We'll reply here. You can close this and come back anytime.", bundle: .module)
    static let conversationEnded = String(localized: "chat.ended", defaultValue: "This conversation has ended.", bundle: .module)
    static let continuesElsewhere = String(localized: "chat.merged", defaultValue: "This conversation continues in another one.", bundle: .module)
    static let continueConversation = String(localized: "chat.merged.action", defaultValue: "Continue conversation", bundle: .module)
    static let startNewConversation = String(localized: "chat.new", defaultValue: "Start a new conversation", bundle: .module)
    static let activeNow = String(localized: "presence.active", defaultValue: "Active now", bundle: .module)
    static let replySoon = String(localized: "presence.soon", defaultValue: "Will reply as soon as possible", bundle: .module)
    static let poweredBy = String(localized: "branding.powered_by", defaultValue: "Powered by KaraDesk", bundle: .module)
    static let team = String(localized: "author.team", defaultValue: "Team", bundle: .module)
    static let you = String(localized: "author.you", defaultValue: "You", bundle: .module)
    static let aiAgent = String(localized: "author.ai_agent", defaultValue: "AI Agent", bundle: .module)
    static let uploading = String(localized: "attachment.uploading", defaultValue: "Uploading…", bundle: .module)
    static let uploadFailed = String(localized: "attachment.failed", defaultValue: "Upload failed", bundle: .module)
    static let fileTooLarge = String(localized: "attachment.too_large", defaultValue: "That file is too large to send.", bundle: .module)
    static let fileTypeNotAllowed = String(localized: "attachment.type", defaultValue: "That type of file can't be sent.", bundle: .module)
    static let rateConversation = String(localized: "csat.prompt", defaultValue: "How would you rate your conversation?", bundle: .module)
    static let addRemark = String(localized: "csat.remark", defaultValue: "Tell us more (optional)", bundle: .module)
    static let thanksForRating = String(localized: "csat.thanks", defaultValue: "Thanks for your feedback!", bundle: .module)
    static let wasThisHelpful = String(localized: "article.reaction", defaultValue: "Did this answer your question?", bundle: .module)
    static let thanksForReaction = String(localized: "article.reaction.thanks", defaultValue: "Thanks for letting us know.", bundle: .module)
    static let offlineTitle = String(localized: "error.offline.title", defaultValue: "You're offline", bundle: .module)
    static let unavailableDetail = String(localized: "error.unavailable.detail", defaultValue: "You can't message us here right now. Please try again later.", bundle: .module)
    static let offlineDetail = String(localized: "error.offline.detail", defaultValue: "Check your connection and try again.", bundle: .module)
    static let offlineBanner = String(localized: "error.offline.banner", defaultValue: "No internet connection", bundle: .module)
    static let loadFailedTitle = String(localized: "error.load.title", defaultValue: "Something went wrong", bundle: .module)
    static let dismiss = String(localized: "action.dismiss", defaultValue: "Dismiss", bundle: .module)
    static let conversationLoadFailed = String(localized: "chat.load_failed", defaultValue: "Couldn't load this conversation", bundle: .module)
    static let messagesLoadFailed = String(localized: "messages.load_failed", defaultValue: "Couldn't load your messages", bundle: .module)
    static let helpLoadFailed = String(localized: "help.load_failed", defaultValue: "Couldn't load help articles", bundle: .module)
    static let articleLoadFailed = String(localized: "article.load_failed", defaultValue: "Couldn't load this article", bundle: .module)
    static let articleUnavailable = String(localized: "article.unavailable", defaultValue: "This article isn't available.", bundle: .module)
    static let chooseOptionToContinue = String(localized: "chat.choose_option", defaultValue: "Choose an option above to continue", bundle: .module)
    static let integrationSeeStatus = String(localized: "integration.see_status", defaultValue: "See the latest status", bundle: .module)
    static let integrationUnavailable = String(localized: "integration.unavailable", defaultValue: "This isn't available right now.", bundle: .module)
    static let integrationLoadFailed = String(localized: "integration.load_failed", defaultValue: "Couldn't load this", bundle: .module)
    static let notSent = String(localized: "composer.not_sent", defaultValue: "Not sent.", bundle: .module)
    static let share = String(localized: "action.share", defaultValue: "Share", bundle: .module)
    static let playVideo = String(localized: "attachment.play", defaultValue: "Play video", bundle: .module)
    static let chooseOne = String(localized: "component.choose", defaultValue: "Choose one", bundle: .module)
    static let messengerUnavailable = String(localized: "messenger.unavailable", defaultValue: "Messaging isn't available", bundle: .module)

    static func replyExpectation(_ replyTime: String?) -> String {
        guard let replyTime, !replyTime.isEmpty else {
            return replySoon
        }

        let phrase = replyTime.lowercased().hasPrefix("in ") ? replyTime : "in \(replyTime)"

        return String(localized: "presence.reply_time", defaultValue: "We typically reply \(phrase)", bundle: .module)
    }

    static func articleCount(_ count: Int) -> String {
        count == 1
            ? String(localized: "help.article_count.one", defaultValue: "1 article", bundle: .module)
            : String(localized: "help.article_count", defaultValue: "\(count) articles", bundle: .module)
    }

    static let collectionsHeader = String(localized: "help.section.collections", defaultValue: "Collections", bundle: .module)
    static let articlesHeader = String(localized: "help.section.articles", defaultValue: "Articles", bundle: .module)
}
