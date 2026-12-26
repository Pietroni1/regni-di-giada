// nascosto.exe secondi cartella exe argomenti...: avvia un programma su un desktop di Windows che non si vede; se non riesce a crearlo non avvia niente.
using System; using System.Runtime.InteropServices; using System.Text;
static class Nascosto {
  [StructLayout(LayoutKind.Sequential)] struct SI { public int cb; public IntPtr r1, desk, titolo; public int x, y, w, h, cx, cy, fill, flags; public short show, r2; public IntPtr r3, i, o, e; }
  [StructLayout(LayoutKind.Sequential)] struct PI { public IntPtr p, t; public int pid, tid; }
  [DllImport("user32.dll", SetLastError = true, CharSet = CharSet.Unicode)] static extern IntPtr CreateDesktopW(string n, IntPtr a, IntPtr b, int f, uint acc, IntPtr s);
  [DllImport("user32.dll")] static extern bool CloseDesktop(IntPtr h);
  [DllImport("kernel32.dll", SetLastError = true, CharSet = CharSet.Unicode)] static extern bool CreateProcessW(string app, StringBuilder riga, IntPtr a, IntPtr b, bool eredita, uint f, IntPtr env, string dir, ref SI s, out PI p);
  [DllImport("kernel32.dll")] static extern uint WaitForSingleObject(IntPtr h, uint ms);
  [DllImport("kernel32.dll")] static extern bool TerminateProcess(IntPtr h, uint c);
  [DllImport("kernel32.dll")] static extern bool GetExitCodeProcess(IntPtr h, out uint c);
  [DllImport("kernel32.dll")] static extern bool SetProcessAffinityMask(IntPtr h, UIntPtr m);
  // il lavoro ("job"): se questo programmino muore, Windows chiude anche quello che ha aperto
  [StructLayout(LayoutKind.Sequential)] struct JB { public long a, b; public uint flag; public UIntPtr mn, mx; public uint n; public UIntPtr aff; public uint pr, sc; }
  [StructLayout(LayoutKind.Sequential)] struct JX { public JB b; public ulong i1, i2, i3, i4, i5, i6; public UIntPtr m1, m2, m3, m4; }
  [DllImport("kernel32.dll")] static extern IntPtr CreateJobObjectW(IntPtr a, IntPtr n);
  [DllImport("kernel32.dll")] static extern bool SetInformationJobObject(IntPtr j, int c, ref JX x, int l);
  [DllImport("kernel32.dll")] static extern bool AssignProcessToJobObject(IntPtr j, IntPtr p);
  static int Main(string[] a) {
    IntPtr d = CreateDesktopW("prove_regni", IntPtr.Zero, IntPtr.Zero, 0, 0x10000000, IntPtr.Zero);
    if (d == IntPtr.Zero) { Console.WriteLine("desktop nascosto non creato: errore " + Marshal.GetLastWin32Error()); return 90; }
    var r = new StringBuilder(32000); r.Append("\"" + a[2] + "\"");
    for (int i = 3; i < a.Length; i++) r.Append(" \"" + a[i] + "\"");
    var s = new SI(); s.cb = Marshal.SizeOf(typeof(SI)); s.desk = Marshal.StringToHGlobalUni("prove_regni"); PI p;
    if (!CreateProcessW(a[2], r, IntPtr.Zero, IntPtr.Zero, false, 0x4000u | 0x08000000u, IntPtr.Zero, a[1], ref s, out p)) { Console.WriteLine("non avviato: errore " + Marshal.GetLastWin32Error()); return 91; }
    IntPtr job = CreateJobObjectW(IntPtr.Zero, IntPtr.Zero); var x = new JX(); x.b.flag = 0x2000; SetInformationJobObject(job, 9, ref x, Marshal.SizeOf(typeof(JX))); if (!AssignProcessToJobObject(job, p.p)) Console.WriteLine("(senza legame)");
    int n = Environment.ProcessorCount; ulong m = 0; for (int i = n / 2; i < n; i++) m |= 1UL << i; SetProcessAffinityMask(p.p, new UIntPtr(m));
    uint c = 92; if (WaitForSingleObject(p.p, (uint)(int.Parse(a[0]) * 1000)) != 0) { TerminateProcess(p.p, 92); Console.WriteLine("tempo scaduto: chiuso"); } else GetExitCodeProcess(p.p, out c);
    CloseDesktop(d); return (int)c;
  }
}
