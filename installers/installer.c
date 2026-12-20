#define UNICODE
#define _UNICODE
#include <windows.h>
#include <stdio.h>
#include <wchar.h>
int wmain(int argc,wchar_t **argv) {
    HRSRC resource=FindResourceW(NULL,MAKEINTRESOURCEW(1),RT_RCDATA);
    if(!resource){fwprintf(stderr,L"Installer resource missing.\n");return 2;}
    DWORD size=SizeofResource(NULL,resource); HGLOBAL loaded=LoadResource(NULL,resource);
    const void *bytes=loaded?LockResource(loaded):NULL;
    if(!bytes||size<64){fwprintf(stderr,L"Installer resource invalid.\n");return 2;}
    if(argc==2&&wcscmp(argv[1],L"--self-test")==0){wprintf(L"PASS: embedded setup script found (%lu bytes).\n",(unsigned long)size);return 0;}
    wchar_t base[MAX_PATH],tmp[MAX_PATH],script[MAX_PATH],exe[32768],sys[MAX_PATH],cmd[MAX_PATH],args[32768];
    if(!GetTempPathW(MAX_PATH,base)||!GetTempFileNameW(base,L"VST",0,tmp))return 3;
    if(swprintf(script,MAX_PATH,L"%ls.cmd",tmp)<0){DeleteFileW(tmp);return 3;}
    if(!MoveFileW(tmp,script)){DeleteFileW(tmp);return 3;}
    HANDLE h=CreateFileW(script,GENERIC_WRITE,0,NULL,TRUNCATE_EXISTING,FILE_ATTRIBUTE_NORMAL,NULL);DWORD wrote=0;
    if(h==INVALID_HANDLE_VALUE||!WriteFile(h,bytes,size,&wrote,NULL)||wrote!=size){if(h!=INVALID_HANDLE_VALUE)CloseHandle(h);DeleteFileW(script);return 3;}CloseHandle(h);
    if(!GetModuleFileNameW(NULL,exe,32768)||!GetSystemDirectoryW(sys,MAX_PATH)){DeleteFileW(script);return 3;}
    SetEnvironmentVariableW(L"VS_BOOTSTRAP_EXE",exe);
    swprintf(cmd,MAX_PATH,L"%ls\\cmd.exe",sys);
    swprintf(args,32768,L"\"%ls\" /d /s /c \"\"%ls\"\"",cmd,script);
    STARTUPINFOW si={0}; PROCESS_INFORMATION pi={0}; si.cb=sizeof(si);
    if(!CreateProcessW(cmd,args,NULL,NULL,TRUE,0,NULL,NULL,&si,&pi)){fwprintf(stderr,L"Could not start setup: %lu\n",(unsigned long)GetLastError());DeleteFileW(script);return 4;}
    WaitForSingleObject(pi.hProcess,INFINITE);DWORD code=1;GetExitCodeProcess(pi.hProcess,&code);
    CloseHandle(pi.hThread);CloseHandle(pi.hProcess);DeleteFileW(script);return (int)code;
}
