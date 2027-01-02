using System;
using System.IO;
using System.Reflection;
using System.Threading;
using System.Windows.Forms;

static class Launcher {
  // sem isso o Windows estica a janela em telas com escala de 125% ou mais, e tudo fica embacado
  [System.Runtime.InteropServices.DllImport("user32.dll")] static extern bool SetProcessDPIAware();

  [STAThread]
  static void Main() {
    SetProcessDPIAware();
    try {
      var asm = Assembly.Load("System.Management.Automation, Version=3.0.0.0, Culture=neutral, PublicKeyToken=31bf3856ad364e35");
      dynamic rs = asm.GetType("System.Management.Automation.Runspaces.RunspaceFactory")
        .GetMethod("CreateRunspace", Type.EmptyTypes).Invoke(null, null);
      rs.ApartmentState = ApartmentState.STA;
      var opt = asm.GetType("System.Management.Automation.Runspaces.PSThreadOptions");
      rs.GetType().GetProperty("ThreadOptions").SetValue(rs, Enum.Parse(opt, "UseCurrentThread"), null);
      rs.Open();
      dynamic ps = asm.GetType("System.Management.Automation.PowerShell").GetMethod("Create", Type.EmptyTypes).Invoke(null, null);
      ps.Runspace = rs;
      using (var r = new StreamReader(Assembly.GetExecutingAssembly().GetManifestResourceStream("app.ps1")))
        ps.AddScript(r.ReadToEnd());
      ps.Invoke();
    } catch (Exception e) { MessageBox.Show(e.Message, "GDV"); }
  }
}
