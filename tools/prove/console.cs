// Solo per Windows: un programma con la sua console (nascosta), chiuso con un Ctrl+C o con la X veri. `kill` di Node su Windows lo ammazza senza avvisarlo,
// e non dice niente di che cosa succede a chi chiude la finestra del server. Lo compila e lo usa ingresso.mjs.
//   console.exe apri «riga di comando»   → scrive il numero del processo      ·      console.exe ctrlc|x numero
using System; using System.Runtime.InteropServices; using System.Text;
static class Prova {
  [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Unicode)] struct Avvio { public int cb; public string a, b, titolo; public int x, y, w, h, cw, ch, fill, flag; public short mostra, c2; public IntPtr r2, i, o, e; }
  [StructLayout(LayoutKind.Sequential)] struct Nato { public IntPtr p, t; public int pid, tid; }
  [DllImport("kernel32.dll", SetLastError = true, CharSet = CharSet.Unicode)] static extern bool CreateProcessW(string app, StringBuilder riga, IntPtr a, IntPtr b, bool eredita, uint come, IntPtr env, string dir, ref Avvio s, out Nato p);
  [DllImport("kernel32.dll")] static extern bool FreeConsole();
  [DllImport("kernel32.dll")] static extern bool AttachConsole(int pid);
  [DllImport("kernel32.dll")] static extern bool SetConsoleCtrlHandler(IntPtr h, bool aggiungi);
  [DllImport("kernel32.dll")] static extern bool GenerateConsoleCtrlEvent(uint evento, uint gruppo);
  [DllImport("kernel32.dll")] static extern IntPtr GetConsoleWindow();
  [DllImport("user32.dll")] static extern bool PostMessage(IntPtr h, uint m, IntPtr w, IntPtr l);
  static int Main(string[] a) {
    if (a[0] == "apri") {
      SetConsoleCtrlHandler(IntPtr.Zero, false);          // chi nasce da qui sente il Ctrl+C anche se chi ha lanciato la prova lo ignorava
      var s = new Avvio(); s.cb = Marshal.SizeOf(typeof(Avvio)); s.flag = 1; s.mostra = 0; Nato n;
      if (!CreateProcessW(null, new StringBuilder(a[1]), IntPtr.Zero, IntPtr.Zero, false, 0x10, IntPtr.Zero, null, ref s, out n)) return 2;      // 0x10: una console nuova, tutta sua
      Console.WriteLine(n.pid); return 0;
    }
    FreeConsole(); if (!AttachConsole(int.Parse(a[1]))) return 3;
    if (a[0] == "x") return PostMessage(GetConsoleWindow(), 0x10, IntPtr.Zero, IntPtr.Zero) ? 0 : 4;
    SetConsoleCtrlHandler(IntPtr.Zero, true); return GenerateConsoleCtrlEvent(0, 0) ? 0 : 5;
  }
}
