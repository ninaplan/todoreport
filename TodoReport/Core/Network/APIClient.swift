import Foundation

// Notion API는 이 클래스를 통해서만 간접 호출 — iOS에서 직접 호출 금지
@MainActor
final class APIClient {
    static let shared = APIClient()

    private let session: URLSession
    private let baseURL: String

    private init() {
        session = URLSession.shared
        baseURL = BackendBaseURL.resolved
    }

    func get<T: Decodable>(_ path: String, params: [String: String] = [:], token: String? = nil) async throws -> T {
        let request = try buildRequest(path: path, method: "GET", params: params, token: token)
        return try await perform(request)
    }

    func post<T: Decodable>(_ path: String, body: Encodable, token: String? = nil) async throws -> T {
        let request = try buildRequest(path: path, method: "POST", body: body, token: token)
        return try await perform(request)
    }

    func patch<T: Decodable>(_ path: String, body: Encodable, token: String? = nil) async throws -> T {
        let request = try buildRequest(path: path, method: "PATCH", body: body, token: token)
        return try await perform(request)
    }

    func delete(_ path: String, token: String? = nil) async throws {
        let request = try buildRequest(path: path, method: "DELETE", token: token)
        let (_, response) = try await session.data(for: request)
        #if DEBUG
        debugLogResponse(response, for: request)
        #endif
        try validate(response, for: request)
    }

    func revokeNotionToken(_ token: String) async throws {
        struct RevokeResponse: Decodable {
            let ok: Bool?
        }
        let _: RevokeResponse = try await post("/api/auth/notion/revoke", body: EmptyRequestBody(), token: token)
    }
}

private struct EmptyRequestBody: Encodable {}

// MARK: - Private

private extension APIClient {
    func buildRequest(
        path: String,
        method: String,
        params: [String: String] = [:],
        body: Encodable? = nil,
        token: String? = nil
    ) throws -> URLRequest {
        guard var components = URLComponents(string: baseURL + path) else {
            throw APIError.invalidURL
        }
        if !params.isEmpty {
            components.queryItems = params.map { URLQueryItem(name: $0.key, value: $0.value) }
        }
        guard let url = components.url else {
            throw APIError.invalidURL
        }

        var request = URLRequest(url: url)
        request.httpMethod = method
        let resolvedToken = token
            ?? PlannerService.shared.selectedPlanner?.resolvedNotionToken
            ?? NotionAuthManager.shared.accessToken
            ?? ""
        request.setValue("Bearer \(resolvedToken)", forHTTPHeaderField: "Authorization")
        // 노션에 새로 만드는 리포트 제목 언어 (서버가 읽음. 없으면 서버는 한국어)
        request.setValue(NotionContentLanguage.current, forHTTPHeaderField: "X-Content-Language")

        if let body {
            request.httpBody = try JSONEncoder().encode(body)
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        }
        #if DEBUG
        debugLogRequest(request, baseURL: baseURL)
        #endif
        return request
    }

    func perform<T: Decodable>(_ request: URLRequest) async throws -> T {
        let (data, response) = try await session.data(for: request)
        #if DEBUG
        debugLogResponse(response, for: request)
        #endif
        try validate(response, for: request)
        do {
            return try JSONDecoder().decode(T.self, from: data)
        } catch {
            AppLogger.shared.error("APIClient", "디코딩 실패 - \(error.localizedDescription)")
            throw APIError.decodingFailed(error)
        }
    }

    func validate(_ response: URLResponse, for request: URLRequest) throws {
        guard let http = response as? HTTPURLResponse else {
            throw APIError.invalidResponse
        }
        guard (200..<300).contains(http.statusCode) else {
            // 노션이 열쇠를 거절함 → 신호만 보낸다 (열쇠 새로 받기·「끊김」 표시는 `NotionConnectionHealth`)
            if http.statusCode == 401,
               request.url?.path.hasPrefix("/api/notion/") == true,
               let header = request.value(forHTTPHeaderField: "Authorization"),
               header.hasPrefix("Bearer ") {
                NotionAuthFailureNotice.post(token: String(header.dropFirst("Bearer ".count)))
            }
            AppLogger.shared.error("APIClient", "HTTP 오류 - statusCode:\(http.statusCode) url:\(http.url?.path ?? "")")
            #if DEBUG
            print("[APIClient] ❌ HTTP \(http.statusCode) - \(http.url?.absoluteString ?? "unknown")")
            #endif
            throw APIError.httpError(statusCode: http.statusCode)
        }
    }

    #if DEBUG
    func debugLogRequest(_ request: URLRequest, baseURL: String) {
        let url = request.url?.absoluteString ?? "unknown"
        let method = request.httpMethod ?? "?"
        print("[APIClient] ➡️ \(method) \(url) (baseURL: \(baseURL))")
    }

    func debugLogResponse(_ response: URLResponse, for request: URLRequest) {
        let url = request.url?.absoluteString ?? "unknown"
        if let http = response as? HTTPURLResponse {
            print("[APIClient] ⬅️ HTTP \(http.statusCode) - \(url)")
        } else {
            print("[APIClient] ⬅️ invalid response - \(url)")
        }
    }
    #endif
}

// MARK: - Error

enum APIError: LocalizedError {
    case invalidURL
    case invalidResponse
    case httpError(statusCode: Int)
    case decodingFailed(Error)

    var errorDescription: String? {
        switch self {
        case .invalidURL:              return String(localized: "잘못된 URL이에요.")
        case .invalidResponse:         return String(localized: "응답을 처리할 수 없어요.")
        case .httpError(let code):     return String(localized: "서버 오류 (\(code))")
        case .decodingFailed(let err): return String(localized: "데이터 파싱 실패: \(err.localizedDescription)")
        }
    }
}

/// 노션에 쓰는 리포트 제목 언어. 앱 언어가 한국어면 "ko", 아니면 "en".
/// 앱 날짜 표시(AppDateFormat)·설정 「언어」와 같은 기준(Locale.current)을 써서 셋이 항상 같게.
enum NotionContentLanguage {
    static var current: String {
        Locale.current.language.languageCode?.identifier == "ko" ? "ko" : "en"
    }
    static var isKorean: Bool { current == "ko" }
}
