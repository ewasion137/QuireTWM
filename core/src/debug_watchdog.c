#define _CRT_SECURE_NO_WARNINGS
#include <windows.h>
#include <dbghelp.h>
#include <share.h>
#include <stdio.h>
#include <stdlib.h>
#include <time.h>

#pragma comment(lib, "dbghelp.lib")

static void log_timestamp(FILE *f) {
    SYSTEMTIME st;
    GetLocalTime(&st);
    fprintf(f, "[%02d:%02d:%02d.%03d] ", st.wHour, st.wMinute, st.wSecond,
            st.wMilliseconds);
}

static void dump_stack(FILE *f, HANDLE hProcess, DWORD threadId,
                       PCONTEXT ctx_override) {
    HANDLE hThread =
        OpenThread(THREAD_GET_CONTEXT | THREAD_SUSPEND_RESUME |
                       THREAD_QUERY_INFORMATION,
                   FALSE, threadId);
    if (!hThread) {
        fprintf(f, "  <OpenThread failed: %lu>\n", GetLastError());
        return;
    }

    CONTEXT ctx;
    ZeroMemory(&ctx, sizeof(ctx));
    ctx.ContextFlags = CONTEXT_FULL;

    if (ctx_override) {
        ctx = *ctx_override;
    } else if (!GetThreadContext(hThread, &ctx)) {
        fprintf(f, "  <GetThreadContext failed: %lu>\n", GetLastError());
        CloseHandle(hThread);
        return;
    }

    SymSetOptions(SYMOPT_LOAD_LINES | SYMOPT_UNDNAME | SYMOPT_DEFERRED_LOADS);
    if (!SymInitialize(hProcess, NULL, TRUE)) {
        fprintf(f, "  <SymInitialize failed: %lu>\n", GetLastError());
        CloseHandle(hThread);
        return;
    }

    STACKFRAME64 frame;
    ZeroMemory(&frame, sizeof(frame));
#ifdef _M_X64
    DWORD machine = IMAGE_FILE_MACHINE_AMD64;
    frame.AddrPC.Offset = ctx.Rip;
    frame.AddrPC.Mode = AddrModeFlat;
    frame.AddrFrame.Offset = ctx.Rbp;
    frame.AddrFrame.Mode = AddrModeFlat;
    frame.AddrStack.Offset = ctx.Rsp;
    frame.AddrStack.Mode = AddrModeFlat;
#else
    DWORD machine = IMAGE_FILE_MACHINE_I386;
    frame.AddrPC.Offset = ctx.Eip;
    frame.AddrPC.Mode = AddrModeFlat;
    frame.AddrFrame.Offset = ctx.Ebp;
    frame.AddrFrame.Mode = AddrModeFlat;
    frame.AddrStack.Offset = ctx.Esp;
    frame.AddrStack.Mode = AddrModeFlat;
#endif

    fprintf(f, "  Stack trace:\n");
    for (int i = 0; i < 32; ++i) {
        if (!StackWalk64(machine, hProcess, hThread, &frame, &ctx, NULL,
                         SymFunctionTableAccess64, SymGetModuleBase64, NULL)) {
            break;
        }
        if (frame.AddrPC.Offset == 0)
            break;

        IMAGEHLP_MODULE64 mod;
        ZeroMemory(&mod, sizeof(mod));
        mod.SizeOfStruct = sizeof(mod);
        const char *mod_name =
            SymGetModuleInfo64(hProcess, frame.AddrPC.Offset, &mod)
                ? mod.ModuleName
                : "?";

        char sym_buf[sizeof(SYMBOL_INFO) + MAX_SYM_NAME];
        PSYMBOL_INFO sym = (PSYMBOL_INFO)sym_buf;
        sym->SizeOfStruct = sizeof(SYMBOL_INFO);
        sym->MaxNameLen = MAX_SYM_NAME;

        DWORD64 disp64 = 0;
        const char *sym_name = "?";
        if (SymFromAddr(hProcess, frame.AddrPC.Offset, &disp64, sym)) {
            sym_name = sym->Name;
        }

        IMAGEHLP_LINE64 line;
        ZeroMemory(&line, sizeof(line));
        line.SizeOfStruct = sizeof(line);
        DWORD disp32 = 0;

        if (SymGetLineFromAddr64(hProcess, frame.AddrPC.Offset, &disp32,
                                 &line)) {
            fprintf(f, "    #%02d %s!%s+0x%llx (%s:%lu)\n", i, mod_name,
                    sym_name, (unsigned long long)disp64, line.FileName,
                    line.LineNumber);
        } else {
            fprintf(f, "    #%02d %s!%s+0x%llx [0x%llx]\n", i, mod_name,
                    sym_name, (unsigned long long)disp64,
                    (unsigned long long)frame.AddrPC.Offset);
        }
    }

    SymCleanup(hProcess);
    CloseHandle(hThread);
}

int main(int argc, char **argv) {
    if (argc < 3)
        return 1;

    DWORD pid = (DWORD)strtoul(argv[1], NULL, 10);
    const char *log_path = argv[2];
    if (pid == 0)
        return 1;

    FILE *log = _fsopen(log_path, "a", _SH_DENYNO);
    if (!log)
        log = fopen("quire_crash.log", "a");

    if (!DebugActiveProcess(pid)) {
        DWORD err = GetLastError();
        if (log) {
            log_timestamp(log);
            fprintf(log,
                    "[WATCHDOG] DebugActiveProcess(%lu) failed (err=%lu, IDE "
                    "debugger likely attached). Monitoring exit code.\n",
                    pid, err);
            fflush(log);
        }
        HANDLE hProc =
            OpenProcess(SYNCHRONIZE | PROCESS_QUERY_LIMITED_INFORMATION, FALSE,
                        pid);
        if (hProc) {
            WaitForSingleObject(hProc, INFINITE);
            DWORD exit_code = 0;
            GetExitCodeProcess(hProc, &exit_code);
            if (log) {
                log_timestamp(log);
                fprintf(log, "[WATCHDOG] Process exited: code=0x%08lX (%lu)\n",
                        exit_code, exit_code);
                fflush(log);
            }
            CloseHandle(hProc);
        }
        if (log)
            fclose(log);
        return 0;
    }

    DebugSetProcessKillOnExit(FALSE);

    if (log) {
        log_timestamp(log);
        fprintf(log, "[WATCHDOG] Attached to PID %lu\n", pid);
        fflush(log);
    }

    HANDLE hProcess = NULL;
    int seen_initial_bp = 0;
    DEBUG_EVENT de;

    while (WaitForDebugEvent(&de, INFINITE)) {
        DWORD status = DBG_CONTINUE;

        switch (de.dwDebugEventCode) {
        case CREATE_PROCESS_DEBUG_EVENT:
            hProcess = de.u.CreateProcessInfo.hProcess;
            if (de.u.CreateProcessInfo.hFile)
                CloseHandle(de.u.CreateProcessInfo.hFile);
            break;

        case LOAD_DLL_DEBUG_EVENT:
            if (de.u.LoadDll.hFile)
                CloseHandle(de.u.LoadDll.hFile);
            break;

        case EXCEPTION_DEBUG_EVENT: {
            EXCEPTION_RECORD *er = &de.u.Exception.ExceptionRecord;
            DWORD code = er->ExceptionCode;

            if (code == EXCEPTION_BREAKPOINT && !seen_initial_bp) {
                seen_initial_bp = 1;
                status = DBG_CONTINUE;
                break;
            }

            if (de.u.Exception.dwFirstChance == 0 || code == 0xC0000409 ||
                code == EXCEPTION_STACK_OVERFLOW) {
                if (log) {
                    log_timestamp(log);
                    fprintf(log,
                            "\n=== [WATCHDOG CRASH] ===\n"
                            "  PID=%lu TID=%lu FirstChance=%lu\n"
                            "  ExceptionCode=0x%08lX Address=0x%p\n",
                            de.dwProcessId, de.dwThreadId,
                            de.u.Exception.dwFirstChance, code,
                            er->ExceptionAddress);
                    for (DWORD p = 0; p < er->NumberParameters && p < 4; ++p) {
                        fprintf(log, "  Param[%lu]=0x%llx\n", p,
                                (unsigned long long)er->ExceptionInformation[p]);
                    }
                    if (hProcess) {
                        dump_stack(log, hProcess, de.dwThreadId, NULL);
                    }
                    fprintf(log, "========================\n");
                    fflush(log);
                }
            }
            status = DBG_EXCEPTION_NOT_HANDLED;
            break;
        }

        case EXIT_PROCESS_DEBUG_EVENT:
            if (log) {
                log_timestamp(log);
                fprintf(log, "[WATCHDOG] Process exited: code=0x%08lX (%lu)\n",
                        de.u.ExitProcess.dwExitCode,
                        de.u.ExitProcess.dwExitCode);
                fflush(log);
            }
            ContinueDebugEvent(de.dwProcessId, de.dwThreadId, DBG_CONTINUE);
            goto done;

        default:
            break;
        }

        ContinueDebugEvent(de.dwProcessId, de.dwThreadId, status);
    }

done:
    if (log)
        fclose(log);
    return 0;
}
