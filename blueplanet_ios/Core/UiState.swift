enum UiState<T> {
    case idle
    case loading
    case success(T)
    case error(String)
}

extension UiState {
    var isLoading: Bool {
        if case .loading = self { return true }
        return false
    }

    var isSuccess: Bool {
        if case .success = self { return true }
        return false
    }
}
