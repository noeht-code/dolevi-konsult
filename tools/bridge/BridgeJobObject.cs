using System;
using System.ComponentModel;
using System.Runtime.InteropServices;
using System.Text;

namespace Dolevi.Bridge {
 public sealed class JobProcess : IDisposable {
  [StructLayout(LayoutKind.Sequential)] struct Basic {
   public long PerProcessUserTimeLimit, PerJobUserTimeLimit;
   public uint LimitFlags;
   public UIntPtr MinimumWorkingSetSize, MaximumWorkingSetSize;
   public uint ActiveProcessLimit;
   public UIntPtr Affinity;
   public uint PriorityClass, SchedulingClass;
  }
  [StructLayout(LayoutKind.Sequential)] struct Io {
   public ulong ReadOperationCount, WriteOperationCount, OtherOperationCount, ReadTransferCount, WriteTransferCount, OtherTransferCount;
  }
  [StructLayout(LayoutKind.Sequential)] struct Extended {
   public Basic BasicLimitInformation;
   public Io IoInfo;
   public UIntPtr ProcessMemoryLimit, JobMemoryLimit, PeakProcessMemoryUsed, PeakJobMemoryUsed;
  }
  [StructLayout(LayoutKind.Sequential, CharSet=CharSet.Unicode)] struct Startup {
   public uint cb;
   public string reserved, desktop, title;
   public uint x,y,xSize,ySize,xChars,yChars,fill,flags;
   public ushort showWindow,reserved2;
   public IntPtr reservedPtr,stdin,stdout,stderr;
  }
  [StructLayout(LayoutKind.Sequential)] struct ProcessInfo {
   public IntPtr process,thread;
   public uint pid,tid;
  }
  [DllImport("kernel32.dll",SetLastError=true,CharSet=CharSet.Unicode)] static extern IntPtr CreateJobObject(IntPtr attributes,string name);
  [DllImport("kernel32.dll",SetLastError=true)] static extern bool SetInformationJobObject(IntPtr job,int kind,ref Extended info,uint length);
  [DllImport("kernel32.dll",SetLastError=true,CharSet=CharSet.Unicode)] static extern bool CreateProcess(string app,StringBuilder command,IntPtr pa,IntPtr ta,bool inherit,uint flags,IntPtr environment,string directory,ref Startup startup,out ProcessInfo pi);
  [DllImport("kernel32.dll",SetLastError=true)] static extern bool AssignProcessToJobObject(IntPtr job,IntPtr process);
  [DllImport("kernel32.dll",SetLastError=true)] static extern uint ResumeThread(IntPtr thread);
  [DllImport("kernel32.dll",SetLastError=true)] static extern bool TerminateProcess(IntPtr process,uint code);
  [DllImport("kernel32.dll",SetLastError=true)] static extern bool CloseHandle(IntPtr handle);
  [DllImport("kernel32.dll",SetLastError=true)] static extern uint WaitForSingleObject(IntPtr handle,uint milliseconds);
  [DllImport("kernel32.dll",SetLastError=true)] static extern bool GetExitCodeProcess(IntPtr process,out uint code);
  IntPtr job,process;
  public uint ProcessId {get; private set;}
  static Win32Exception Error(){return new Win32Exception(Marshal.GetLastWin32Error());}
  // Containment primitive only: no redirected streams or Codex authorization.
  public static JobProcess Start(string executable,string arguments,string directory) {
   if(!System.IO.Path.IsPathRooted(executable) || executable.Contains("\"")) throw new ArgumentException("Absolute executable required");
   var result=new JobProcess();
   ProcessInfo pi=new ProcessInfo();
   bool assigned=false;
   try {
    result.job=CreateJobObject(IntPtr.Zero,null);
    if(result.job==IntPtr.Zero) throw Error();
    var limits=new Extended();
    limits.BasicLimitInformation.LimitFlags=0x2000;
    if(!SetInformationJobObject(result.job,9,ref limits,(uint)Marshal.SizeOf(typeof(Extended)))) throw Error();
    var si=new Startup(); si.cb=(uint)Marshal.SizeOf(typeof(Startup));
    if(!CreateProcess(executable,new StringBuilder("\""+executable+"\" "+arguments),IntPtr.Zero,IntPtr.Zero,false,0x08000004,IntPtr.Zero,directory,ref si,out pi)) throw Error();
    result.process=pi.process; result.ProcessId=pi.pid;
    if(!AssignProcessToJobObject(result.job,pi.process)) throw Error();
    assigned=true;
    if(ResumeThread(pi.thread)==0xffffffff) throw Error();
    return result;
   } catch {
    if(pi.process!=IntPtr.Zero && !assigned) {
     TerminateProcess(pi.process,1);
     WaitForSingleObject(pi.process,5000);
    }
    result.Dispose(); throw;
   } finally { if(pi.thread!=IntPtr.Zero) CloseHandle(pi.thread); }
  }
  public bool Wait(int milliseconds) {
   if(process==IntPtr.Zero || milliseconds<0) throw new InvalidOperationException();
   uint r=WaitForSingleObject(process,(uint)milliseconds);
   if(r==0) return true;
   if(r==258) return false;
   throw Error();
  }
  public uint ExitCode {
   get { uint code; if(!Wait(0)) throw new InvalidOperationException("Still running"); if(!GetExitCodeProcess(process,out code)) throw Error(); return code; }
  }
  public void Dispose() {
   if(job!=IntPtr.Zero){CloseHandle(job);job=IntPtr.Zero;}
   if(process!=IntPtr.Zero){CloseHandle(process);process=IntPtr.Zero;}
  }
 }
}
