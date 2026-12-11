import Foundation
import Testing

@testable import Hugo

struct HelpTopicTests {
    @Test
    func topicsFollowTheTabOrder() {
        #expect(HelpTopic.allCases == [.reports, .planner, .serviceYear])
    }

    @Test
    func everyTopicHasArticles() {
        for topic in HelpTopic.allCases {
            #expect(!topic.articles.isEmpty)
        }
    }

    @Test
    func everyArticleIsInExactlyOneTopic() {
        let listed = HelpTopic.allCases.flatMap(\.articles)
        #expect(listed.count == HelpArticle.allCases.count)
        #expect(Set(listed) == Set(HelpArticle.allCases))
    }

    @Test
    func topicsHoldTheAgreedArticles() {
        #expect(HelpTopic.reports.articles == [.sendingYourReport, .roundingRules, .fieldServiceAndCredit])
        #expect(HelpTopic.planner.articles == [.planningYourMonth])
        #expect(HelpTopic.serviceYear.articles == [.targetThisMonth, .yearTotal, .earlierMonths])
    }
}
