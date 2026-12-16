#include <flutter/dart_project.h>
#include <flutter/flutter_view_controller.h>
#include <windows.h>

#include <algorithm>

#include "flutter_window.h"
#include "utils.h"

namespace {

// Opening size in logical pixels: room for People's list and a person's
// page side by side, and it still fits a 1366x768 laptop (vault: D039).
constexpr int kOpeningWidth = 1200;
constexpr int kOpeningHeight = 800;

// Centred in the primary screen's work area (no taskbar), shrunk to fit
// a small screen. Logical pixels: Win32Window::Create scales them.
void OpeningBounds(Win32Window::Point* origin, Win32Window::Size* size) {
  RECT work;
  ::SystemParametersInfo(SPI_GETWORKAREA, 0, &work, 0);
  const POINT corner = {work.left, work.top};
  const double scale =
      FlutterDesktopGetDpiForMonitor(
          ::MonitorFromPoint(corner, MONITOR_DEFAULTTOPRIMARY)) /
      96.0;
  const int work_width = static_cast<int>((work.right - work.left) / scale);
  const int work_height = static_cast<int>((work.bottom - work.top) / scale);
  const int width = std::min(kOpeningWidth, work_width);
  const int height = std::min(kOpeningHeight, work_height);
  *size = Win32Window::Size(width, height);
  *origin = Win32Window::Point(
      static_cast<int>(work.left / scale) + (work_width - width) / 2,
      static_cast<int>(work.top / scale) + (work_height - height) / 2);
}

}  // namespace

int APIENTRY wWinMain(_In_ HINSTANCE instance, _In_opt_ HINSTANCE prev,
                      _In_ wchar_t *command_line, _In_ int show_command) {
  // Attach to console when present (e.g., 'flutter run') or create a
  // new console when running with a debugger.
  if (!::AttachConsole(ATTACH_PARENT_PROCESS) && ::IsDebuggerPresent()) {
    CreateAndAttachConsole();
  }

  // Initialize COM, so that it is available for use in the library and/or
  // plugins.
  ::CoInitializeEx(nullptr, COINIT_APARTMENTTHREADED);

  flutter::DartProject project(L"data");

  std::vector<std::string> command_line_arguments =
      GetCommandLineArguments();

  project.set_dart_entrypoint_arguments(std::move(command_line_arguments));

  FlutterWindow window(project);
  Win32Window::Point origin(0, 0);
  Win32Window::Size size(kOpeningWidth, kOpeningHeight);
  OpeningBounds(&origin, &size);
  if (!window.Create(L"Orbit", origin, size)) {
    return EXIT_FAILURE;
  }
  window.SetQuitOnClose(true);

  ::MSG msg;
  while (::GetMessage(&msg, nullptr, 0, 0)) {
    ::TranslateMessage(&msg);
    ::DispatchMessage(&msg);
  }

  ::CoUninitialize();
  return EXIT_SUCCESS;
}
