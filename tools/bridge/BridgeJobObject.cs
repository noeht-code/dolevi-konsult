using System;
using System.ComponentModel;
using System.Runtime.InteropServices;
using System.Text;
using System.IO;
using Microsoft.Win32.SafeHandles;
using System.Threading;
using System.Threading.Tasks;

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
  [StructLayout(LayoutKind.Sequential)] struct StartupEx { public Startup startup; public IntPtr attributes; }
  [StructLayout(LayoutKind.Sequential)] struct Security { public int length; public IntPtr descriptor; public int inherit; }
  [StructLayout(LayoutKind.Sequential)] struct Accounting {
   public long totalUser,totalKernel,periodUser,periodKernel;
   public uint faults,total,active,terminated;
  }
  [DllImport("kernel32.dll",SetLastError=true)] static extern bool CreatePipe(out IntPtr read,out IntPtr write,ref Security security,uint size);
  [DllImport("kernel32.dll",SetLastError=true)] static extern bool SetHandleInformation(IntPtr handle,uint mask,uint flags);
  [DllImport("kernel32.dll",SetLastError=true)] static extern bool InitializeProcThreadAttributeList(IntPtr list,int count,int flags,ref IntPtr size);
  [DllImport("kernel32.dll",SetLastError=true)] static extern bool UpdateProcThreadAttribute(IntPtr list,uint flags,IntPtr attribute,IntPtr value,IntPtr size,IntPtr previous,IntPtr returned);
  [DllImport("kernel32.dll")] static extern void DeleteProcThreadAttributeList(IntPtr list);
  [DllImport("kernel32.dll",EntryPoint="CreateProcessW",SetLastError=true,CharSet=CharSet.Unicode)] static extern bool CreateProcessEx(string app,StringBuilder command,IntPtr pa,IntPtr ta,bool inherit,uint flags,IntPtr environment,string directory,ref StartupEx startup,out ProcessInfo pi);
  [DllImport("kernel32.dll",SetLastError=true)] static extern bool TerminateJobObject(IntPtr job,uint code);
  [DllImport("kernel32.dll",SetLastError=true)] static extern bool QueryInformationJobObject(IntPtr job,int kind,out Accounting info,uint length,IntPtr returned);
  IntPtr job,process;
  public StreamReader StandardOutput {get; private set;}
  public StreamReader StandardError {get; private set;}
  public StreamWriter StandardInput {get; private set;}
  static void Close(ref IntPtr h){if(h!=IntPtr.Zero){CloseHandle(h);h=IntPtr.Zero;}}
  static FileStream Take(ref IntPtr h,FileAccess access){
   var safe=new SafeFileHandle(h,true); h=IntPtr.Zero;
   try{return new FileStream(safe,access,4096,false);}catch{safe.Dispose();throw;}
  }
  public static JobProcess StartRedirected(string executable,string arguments,string directory,bool hasInput){
   if(!Path.IsPathRooted(executable)||executable.Contains("\"")) throw new ArgumentException("Absolute executable required");
   var result=new JobProcess();
   IntPtr ir=IntPtr.Zero,iw=IntPtr.Zero,or=IntPtr.Zero,ow=IntPtr.Zero,er=IntPtr.Zero,ew=IntPtr.Zero;
   IntPtr list=IntPtr.Zero,handles=IntPtr.Zero,jobs=IntPtr.Zero,size=IntPtr.Zero;
   bool initialized=false;
   ProcessInfo pi=new ProcessInfo();
   try{
    result.job=CreateJobObject(IntPtr.Zero,null);
    if(result.job==IntPtr.Zero) throw Error();
    var limits=new Extended(); limits.BasicLimitInformation.LimitFlags=0x2000;
    if(!SetInformationJobObject(result.job,9,ref limits,(uint)Marshal.SizeOf(typeof(Extended)))) throw Error();
    var sa=new Security();sa.length=Marshal.SizeOf(typeof(Security));sa.inherit=1;
    if(!CreatePipe(out ir,out iw,ref sa,0)||!CreatePipe(out or,out ow,ref sa,0)||!CreatePipe(out er,out ew,ref sa,0)) throw Error();
    if(!SetHandleInformation(iw,1,0)||!SetHandleInformation(or,1,0)||!SetHandleInformation(er,1,0)) throw Error();
    InitializeProcThreadAttributeList(IntPtr.Zero,2,0,ref size);
    if(size==IntPtr.Zero) throw Error();
    list=Marshal.AllocHGlobal(size);
    if(!InitializeProcThreadAttributeList(list,2,0,ref size)) throw Error();
    initialized=true;
    handles=Marshal.AllocHGlobal(3*IntPtr.Size);
    Marshal.WriteIntPtr(handles,0,ir);Marshal.WriteIntPtr(handles,IntPtr.Size,ow);Marshal.WriteIntPtr(handles,2*IntPtr.Size,ew);
    jobs=Marshal.AllocHGlobal(IntPtr.Size);Marshal.WriteIntPtr(jobs,result.job);
    if(!UpdateProcThreadAttribute(list,0,new IntPtr(0x20002),handles,new IntPtr(3*IntPtr.Size),IntPtr.Zero,IntPtr.Zero)) throw Error();
    if(!UpdateProcThreadAttribute(list,0,new IntPtr(0x2000D),jobs,new IntPtr(IntPtr.Size),IntPtr.Zero,IntPtr.Zero)) throw Error();
    var si=new StartupEx();si.startup.cb=(uint)Marshal.SizeOf(typeof(StartupEx));si.startup.flags=0x100;
    si.startup.stdin=ir;si.startup.stdout=ow;si.startup.stderr=ew;si.attributes=list;
    if(!CreateProcessEx(executable,new StringBuilder("\""+executable+"\" "+arguments),IntPtr.Zero,IntPtr.Zero,true,0x08080004,IntPtr.Zero,directory,ref si,out pi)) throw Error();
    result.process=pi.process;result.ProcessId=pi.pid;
    Close(ref ir);Close(ref ow);Close(ref ew);
    result.StandardOutput=new StreamReader(Take(ref or,FileAccess.Read),Encoding.UTF8);
    result.StandardError=new StreamReader(Take(ref er,FileAccess.Read),Encoding.UTF8);
    if(hasInput){result.StandardInput=new StreamWriter(Take(ref iw,FileAccess.Write),new UTF8Encoding(false));result.StandardInput.AutoFlush=true;}
    else Close(ref iw);
    if(ResumeThread(pi.thread)==0xffffffff) throw Error();
    return result;
   }catch{result.Dispose();throw;}
   finally{
    Close(ref pi.thread);Close(ref ir);Close(ref iw);Close(ref or);Close(ref ow);Close(ref er);Close(ref ew);
    if(initialized)DeleteProcThreadAttributeList(list);
    if(list!=IntPtr.Zero)Marshal.FreeHGlobal(list);
    if(handles!=IntPtr.Zero)Marshal.FreeHGlobal(handles);
    if(jobs!=IntPtr.Zero)Marshal.FreeHGlobal(jobs);
   }
  }
  public uint ActiveProcesses {
   get {Accounting a;if(!QueryInformationJobObject(job,1,out a,(uint)Marshal.SizeOf(typeof(Accounting)),IntPtr.Zero))throw Error();return a.active;}
  }
  public bool StopJob(int milliseconds){
   if(ActiveProcesses==0)return true;
   if(!TerminateJobObject(job,1))throw Error();
   var clock=System.Diagnostics.Stopwatch.StartNew();
   while(ActiveProcesses!=0 && clock.ElapsedMilliseconds<milliseconds)Thread.Sleep(20);
   return ActiveProcesses==0;
  }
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
  // Run synchronous pipe operations off the supervisor thread.
  public Task SendInput(string text){
   return Task.Factory.StartNew(delegate {
    StandardInput.WriteLine(text);
    StandardInput.Close();
   },CancellationToken.None,TaskCreationOptions.LongRunning,TaskScheduler.Default);
  }
  public Task ReleaseAsync(Task[] pending){
   // Close kernel containment first, before waiting for any pipe operation.
   CloseKernel();
   return Task.Factory.StartNew(delegate {
    foreach(Task t in pending){if(t!=null){try{t.GetAwaiter().GetResult();}catch(Exception){}}}
    DisposeStreams();
   },CancellationToken.None,TaskCreationOptions.LongRunning,TaskScheduler.Default);
  }
  void CloseKernel(){
   if(job!=IntPtr.Zero){CloseHandle(job);job=IntPtr.Zero;}
   if(process!=IntPtr.Zero){CloseHandle(process);process=IntPtr.Zero;}
  }
  void DisposeStreams(){
   if(StandardInput!=null){try{StandardInput.Dispose();}catch(IOException){} }
   if(StandardOutput!=null)StandardOutput.Dispose();
   if(StandardError!=null)StandardError.Dispose();
  }
  public void Dispose(){CloseKernel();DisposeStreams();}
 }
}
