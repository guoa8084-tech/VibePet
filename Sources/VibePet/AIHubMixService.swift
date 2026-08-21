import Foundation

struct AIHubMixConfig: Codable {
    var apiKey: String
    var model: String
    var endpoint: String

    var isComplete: Bool {
        !apiKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        !model.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        !endpoint.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }
}

struct AIHubMixMessage: Codable {
    let role: String
    let content: String
}

enum AIHubMixConfigStore {
    private static var configURL: URL? {
        guard let applicationSupport = FileManager.default.urls(
            for: .applicationSupportDirectory,
            in: .userDomainMask
        ).first else { return nil }
        return applicationSupport
            .appendingPathComponent("VibePet", isDirectory: true)
            .appendingPathComponent("aihubmix-config.json")
    }

    static func load() -> AIHubMixConfig? {
        guard
            let configURL,
            let data = try? Data(contentsOf: configURL)
        else { return nil }
        return try? JSONDecoder().decode(AIHubMixConfig.self, from: data)
    }

    static func save(_ config: AIHubMixConfig) throws {
        guard let configURL else { throw AIHubMixError.configurationStorageUnavailable }
        let directoryURL = configURL.deletingLastPathComponent()
        try FileManager.default.createDirectory(
            at: directoryURL,
            withIntermediateDirectories: true
        )
        let data = try JSONEncoder().encode(config)
        try data.write(to: configURL, options: .atomic)
        try FileManager.default.setAttributes(
            [.posixPermissions: 0o600],
            ofItemAtPath: configURL.path
        )
    }
}

enum AIHubMixError: LocalizedError {
    case configurationStorageUnavailable
    case invalidEndpoint
    case invalidResponse
    case api(statusCode: Int, message: String)
    case emptyReply

    var errorDescription: String? {
        switch self {
        case .configurationStorageUnavailable:
            return "无法访问本地配置目录。"
        case .invalidEndpoint:
            return "接口地址不正确。"
        case .invalidResponse:
            return "AIHubMix 返回了无法识别的数据。"
        case let .api(statusCode, message):
            return "AIHubMix 请求失败（\(statusCode)）：\(message)"
        case .emptyReply:
            return "模型没有返回文字内容。"
        }
    }
}

enum AIHubMixClient {
    private struct RequestBody: Encodable {
        let model: String
        let messages: [AIHubMixMessage]
    }

    private struct CompletionResponse: Decodable {
        struct Choice: Decodable {
            struct Message: Decodable {
                let content: String?
            }
            let message: Message
        }
        let choices: [Choice]
    }

    private struct ErrorResponse: Decodable {
        struct APIError: Decodable {
            let message: String
        }
        let error: APIError
    }

    static func send(
        messages: [AIHubMixMessage],
        config: AIHubMixConfig
    ) async throws -> String {
        guard let url = URL(string: config.endpoint) else {
            throw AIHubMixError.invalidEndpoint
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.timeoutInterval = 90
        request.setValue("Bearer \(config.apiKey)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONEncoder().encode(
            RequestBody(model: config.model, messages: messages)
        )

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let httpResponse = response as? HTTPURLResponse else {
            throw AIHubMixError.invalidResponse
        }

        guard (200...299).contains(httpResponse.statusCode) else {
            let apiMessage = (try? JSONDecoder().decode(ErrorResponse.self, from: data))?.error.message
                ?? String(data: data, encoding: .utf8)
                ?? "未知错误"
            throw AIHubMixError.api(statusCode: httpResponse.statusCode, message: apiMessage)
        }

        guard
            let reply = try? JSONDecoder().decode(CompletionResponse.self, from: data),
            let content = reply.choices.first?.message.content?
                .trimmingCharacters(in: .whitespacesAndNewlines),
            !content.isEmpty
        else {
            throw AIHubMixError.emptyReply
        }
        return content
    }
}
