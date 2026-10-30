import Foundation

/// Direction in which a terminal pane is split.
public enum SplitDirection: String, Codable, Sendable {
    /// Split side by side (left and right panes)
    case vertical
    /// Split stacked (top and bottom panes)
    case horizontal
}

/// Direction for keyboard-based pane focus navigation.
public enum NavigationDirection: Sendable {
    case left
    case right
    case up
    case down
}

/// Recursive binary tree representation of split terminal panes.
@MainActor
public indirect enum PaneNode: @MainActor Identifiable {
    case leaf(PaneSession)
    case split(id: UUID, direction: SplitDirection, ratio: Double, first: PaneNode, second: PaneNode)

    public var id: UUID {
        switch self {
        case .leaf(let session):
            return session.id
        case .split(let id, _, _, _, _):
            return id
        }
    }

    /// Returns all active pane sessions contained within this subtree in depth-first order.
    public var allSessions: [PaneSession] {
        switch self {
        case .leaf(let session):
            return [session]
        case .split(_, _, _, let first, let second):
            return first.allSessions + second.allSessions
        }
    }

    /// Finds a session by its UUID.
    public func findSession(byId targetId: UUID) -> PaneSession? {
        switch self {
        case .leaf(let session):
            return session.id == targetId ? session : nil
        case .split(_, _, _, let first, let second):
            return first.findSession(byId: targetId) ?? second.findSession(byId: targetId)
        }
    }

    /// Checks if a session with the given ID exists in this subtree.
    public func containsSession(id targetId: UUID) -> Bool {
        return findSession(byId: targetId) != nil
    }

    /// Splits a target leaf pane into two child panes along the given direction.
    public func splitPane(targetId: UUID, direction: SplitDirection, newSession: PaneSession) -> PaneNode {
        switch self {
        case .leaf(let session):
            if session.id == targetId {
                return .split(
                    id: UUID(),
                    direction: direction,
                    ratio: 0.5,
                    first: .leaf(session),
                    second: .leaf(newSession)
                )
            }
            return self

        case .split(let id, let dir, let ratio, let first, let second):
            if first.containsSession(id: targetId) {
                let newFirst = first.splitPane(targetId: targetId, direction: direction, newSession: newSession)
                return .split(id: id, direction: dir, ratio: ratio, first: newFirst, second: second)
            } else if second.containsSession(id: targetId) {
                let newSecond = second.splitPane(targetId: targetId, direction: direction, newSession: newSession)
                return .split(id: id, direction: dir, ratio: ratio, first: first, second: newSecond)
            }
            return self
        }
    }

    /// Closes a target pane. Returns `nil` if the root leaf itself is closed;
    /// otherwise returns the pruned tree with sibling collapsed when appropriate.
    public func closePane(targetId: UUID) -> PaneNode? {
        switch self {
        case .leaf(let session):
            return session.id == targetId ? nil : self

        case .split(let id, let dir, let ratio, let first, let second):
            if first.containsSession(id: targetId) {
                guard let newFirst = first.closePane(targetId: targetId) else {
                    // First child was entirely eliminated; promote second child
                    return second
                }
                return .split(id: id, direction: dir, ratio: ratio, first: newFirst, second: second)
            } else if second.containsSession(id: targetId) {
                guard let newSecond = second.closePane(targetId: targetId) else {
                    // Second child was entirely eliminated; promote first child
                    return first
                }
                return .split(id: id, direction: dir, ratio: ratio, first: first, second: newSecond)
            }
            return self
        }
    }

    /// Updates the split ratio (clamped to 0.1 ... 0.9) for a specific split node.
    public func updateRatio(splitId: UUID, newRatio: Double) -> PaneNode {
        let clampedRatio = max(0.1, min(0.9, newRatio))
        switch self {
        case .leaf:
            return self
        case .split(let id, let dir, let ratio, let first, let second):
            if id == splitId {
                return .split(id: id, direction: dir, ratio: clampedRatio, first: first, second: second)
            }
            return .split(
                id: id,
                direction: dir,
                ratio: ratio,
                first: first.updateRatio(splitId: splitId, newRatio: clampedRatio),
                second: second.updateRatio(splitId: splitId, newRatio: clampedRatio)
            )
        }
    }

    /// Finds a neighboring session when navigating with directional arrow keys.
    public func findNeighbor(of currentId: UUID, in direction: NavigationDirection) -> UUID? {
        let sessions = allSessions
        guard let currentIndex = sessions.firstIndex(where: { $0.id == currentId }) else {
            return nil
        }
        switch direction {
        case .right, .down:
            let nextIndex = (currentIndex + 1) % sessions.count
            return sessions[nextIndex].id
        case .left, .up:
            let prevIndex = (currentIndex - 1 + sessions.count) % sessions.count
            return sessions[prevIndex].id
        }
    }
}
