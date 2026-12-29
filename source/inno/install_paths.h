#pragma once
#include <windows.h>
#include <string>

namespace InstallPaths {
// Callers pass the actual managed destination. Validate every existing
// ancestor individually without scanning unrelated children.
inline DWORD inspect(const wchar_t* path, bool directory, bool probeWrite) {
    if (!path || wcslen(path) < 4 || path[1] != L':' || path[2] != L'\\')
        return ERROR_INVALID_NAME;
    wchar_t full[32768];
    const auto size = GetFullPathNameW(path, 32768, full, nullptr);
    if (!size || size >= 32768 || _wcsicmp(full, path) != 0 ||
        std::wstring(path + 2).find_first_of(L":<>\"|?*/") != std::wstring::npos)
        return ERROR_INVALID_NAME;
    const std::wstring text(path);
    for (size_t end = 3;;) {
        end = text.find(L'\\', end);
        const bool leaf = end == std::wstring::npos;
        const auto part = leaf ? text : text.substr(0, end);
        if (part.back() == L'.' || part.back() == L' ')
            return ERROR_INVALID_NAME;
        const DWORD attr = GetFileAttributesW(part.c_str());
        if (attr == INVALID_FILE_ATTRIBUTES) {
            const DWORD error = GetLastError();
            if (error == ERROR_FILE_NOT_FOUND || error == ERROR_PATH_NOT_FOUND) return ERROR_SUCCESS;
            return error;
        }
        if (attr & FILE_ATTRIBUTE_REPARSE_POINT) return ERROR_REPARSE_TAG_INVALID;
        if (((attr & FILE_ATTRIBUTE_DIRECTORY) != 0) != (!leaf || directory))
            return ERROR_DIRECTORY;
        if (leaf) break;
        ++end;
    }
    if (!probeWrite || directory) return ERROR_SUCCESS;
    HANDLE file = CreateFileW(path, GENERIC_WRITE | DELETE,
        FILE_SHARE_READ | FILE_SHARE_WRITE | FILE_SHARE_DELETE, nullptr,
        OPEN_EXISTING, FILE_FLAG_OPEN_REPARSE_POINT, nullptr);
    if (file != INVALID_HANDLE_VALUE) {
        CloseHandle(file);
        return ERROR_SUCCESS;
    }
    const DWORD error = GetLastError();
    return error == ERROR_FILE_NOT_FOUND || error == ERROR_PATH_NOT_FOUND ? ERROR_SUCCESS : error;
}

inline bool coreDirectories(const std::wstring& root) {
    const auto patch = root + L"\\ChineseLauncher";
    if (inspect((patch + L"\\.inno").c_str(), true, false) ||
        inspect((patch + L"\\.inno\\install-state.ini").c_str(), false, false) ||
        inspect((patch + L"\\.inno\\support.dll").c_str(), false, false))
        return false;
    WIN32_FIND_DATAW data{};
    const auto metadata = patch + L"\\.inno\\";
    HANDLE find = FindFirstFileW((metadata + L"unins*").c_str(), &data);
    if (find == INVALID_HANDLE_VALUE) {
        const auto error = GetLastError();
        return error == ERROR_FILE_NOT_FOUND || error == ERROR_PATH_NOT_FOUND;
    }
    DWORD error = ERROR_SUCCESS;
    do {
        std::wstring name(data.cFileName);
        const auto dot = name.find_last_of(L'.');
        if (dot != std::wstring::npos && dot == 8 &&
            name.find_first_not_of(L"0123456789", 5) == dot &&
            (_wcsicmp(name.c_str() + dot, L".exe") == 0 ||
             _wcsicmp(name.c_str() + dot, L".dat") == 0 ||
             _wcsicmp(name.c_str() + dot, L".msg") == 0)) {
            error = inspect((metadata + name).c_str(), false, false);
            if (error) break;
        }
    } while (FindNextFileW(find, &data));
    if (!error) {
        const auto end = GetLastError();
        if (end != ERROR_NO_MORE_FILES) error = end;
    }
    FindClose(find);
    return error == ERROR_SUCCESS;
}
}

extern "C" __declspec(dllexport) DWORD __stdcall InspectManagedInstallPath(
    const wchar_t* path, BOOL directory, BOOL probeWrite) {
    try { return InstallPaths::inspect(path, directory != FALSE, probeWrite != FALSE); }
    catch (...) { return ERROR_GEN_FAILURE; }
}
