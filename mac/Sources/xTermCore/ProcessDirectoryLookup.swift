import Foundation
#if canImport(Darwin)
import Darwin
#endif

/// Utilities for resolving a process's current working directory via Darwin libproc or shell terminal titles.
public enum ProcessDirectoryLookup {
    /// Queries the real-time working directory of a process by its PID using Darwin proc_pidinfo.
    public static func currentDirectory(for pid: pid_t) -> String? {
        guard pid > 0 else { return nil }
        #if canImport(Darwin)
        var pathInfo = proc_vnodepathinfo()
        let size = Int32(MemoryLayout<proc_vnodepathinfo>.size)
        let result = proc_pidinfo(pid, PROC_PIDVNODEPATHINFO, 0, &pathInfo, size)
        guard result == size else { return nil }
        let rawPath = withUnsafeBytes(of: &pathInfo.pvi_cdir.vip_path) { ptr -> String? in
            guard let baseAddress = ptr.bindMemory(to: CChar.self).baseAddress else { return nil }
            let path = String(cString: baseAddress)
            return path.isEmpty ? nil : path
        }
        guard let path = rawPath else { return nil }
        if path.hasPrefix("/private/") {
            return String(path.dropFirst("/private".count))
        }
        return path
        #else
        return nil
        #endif
    }

    /// Extracts a directory path from a shell terminal title string (e.g. "user@host: ~/Documents/AI_CODE/XHub" or "user@host:~/Documents/AI_CODE/XHub").
    public static func extractPath(from title: String) -> String? {
        var pathPart = title.trimmingCharacters(in: .whitespacesAndNewlines)
        if let colonIndex = pathPart.lastIndex(of: ":") {
            pathPart = String(pathPart[pathPart.index(after: colonIndex)...]).trimmingCharacters(in: .whitespacesAndNewlines)
        }

        let home = FileManager.default.homeDirectoryForCurrentUser.path
        if pathPart == "~" {
            return home
        } else if pathPart.hasPrefix("~/") {
            let expanded = home + "/" + pathPart.dropFirst(2)
            if FileManager.default.fileExists(atPath: expanded) {
                return expanded
            }
        } else if pathPart.hasPrefix("/") {
            if FileManager.default.fileExists(atPath: pathPart) {
                return pathPart
            }
        }
        return nil
    }
}
