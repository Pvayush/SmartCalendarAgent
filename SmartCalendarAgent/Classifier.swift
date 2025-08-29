import Foundation
import NaturalLanguage
import CoreML

final class RelevanceClassifier {

    private lazy var nlModel: NLModel? = {

        let core = try? SmartCalendarEmailClassifier(configuration: MLModelConfiguration()).model
        return try? NLModel(mlModel: core!)
    }()

    func isRelevant(_ text: String) -> (Bool, Double) {
        guard let label = nlModel?.predictedLabel(for: text) else { return (true, 0.5) }
      
        return (label.lowercased() == "relevant", label.lowercased() == "relevant" ? 0.8 : 0.2)
    }
}
