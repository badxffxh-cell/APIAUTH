using System;
using System.Reflection;
using System.Runtime.InteropServices;
using System.Runtime.Versioning;
using System.Windows.Forms;

[assembly: AssemblyTitle("Calculadora ICMS-ST")]
[assembly: AssemblyDescription("Calculadora de ICMS por substituição tributária entre estados")]
[assembly: AssemblyProduct("Calculadora ICMS-ST")]
[assembly: AssemblyCopyright("2026")]
[assembly: AssemblyVersion("1.0.0.0")]
[assembly: AssemblyFileVersion("1.0.0.0")]
[assembly: ComVisible(false)]
[assembly: TargetFramework(".NETFramework,Version=v4.8", FrameworkDisplayName = ".NET Framework 4.8")]

namespace CalculadoraICMSST
{
    static class Program
    {
        [DllImport("user32.dll")]
        static extern bool SetProcessDPIAware();

        [STAThread]
        static void Main()
        {
            // Deixa o texto nítido em notebooks com zoom de tela (125%, 150%...).
            if (Environment.OSVersion.Platform == PlatformID.Win32NT && Environment.OSVersion.Version.Major >= 6)
            {
                try { SetProcessDPIAware(); } catch { }
            }

            Application.EnableVisualStyles();
            Application.SetCompatibleTextRenderingDefault(false);
            Application.SetUnhandledExceptionMode(UnhandledExceptionMode.CatchException);
            Application.ThreadException += (s, e) =>
                MessageBox.Show("Ocorreu um erro inesperado:\n\n" + e.Exception.Message,
                    "Calculadora ICMS-ST", MessageBoxButtons.OK, MessageBoxIcon.Error);

            Application.Run(new FormPrincipal());
        }
    }
}
