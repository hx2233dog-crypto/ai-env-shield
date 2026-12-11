using System;
using System.Diagnostics;
using System.IO;
using System.Net;
using System.Reflection;
using System.Security.Principal;
using System.Windows.Forms;

[assembly: AssemblyTitle("AI-Env-Shield")]
[assembly: AssemblyDescription("Zero-Leak AI Desktop Guard & Clash Chain Helper")]
[assembly: AssemblyCompany("Plainwork Lab")]
[assembly: AssemblyProduct("AI-Env-Shield")]
[assembly: AssemblyCopyright("Copyright © 2026 Plainwork Lab · https://github.com/hx2233dog-crypto/ai-env-shield")]
[assembly: AssemblyVersion("3.8.0.0")]
[assembly: AssemblyFileVersion("3.8.0.0")]

namespace AIEnvShield
{
    static class Program
    {
        [STAThread]
        static void Main()
        {
            try
            {
                if (!IsAdministrator())
                {
                    var elevate = new ProcessStartInfo();
                    elevate.FileName = Application.ExecutablePath;
                    elevate.Verb = "runas";
                    elevate.UseShellExecute = true;
                    try { Process.Start(elevate); } catch { }
                    return;
                }

                string baseDir = AppDomain.CurrentDomain.BaseDirectory;
                string serverPs1 = Path.Combine(baseDir, "server.ps1");
                if (!File.Exists(serverPs1))
                {
                    MessageBox.Show("未找到核心文件 server.ps1，请完整解压后再双击运行。", "AI-Env-Shield", MessageBoxButtons.OK, MessageBoxIcon.Error);
                    return;
                }

                if (IsServerRunning())
                {
                    OpenAppWindow("http://127.0.0.1:18765/");
                    return;
                }

                var psi = new ProcessStartInfo();
                psi.FileName = "powershell.exe";
                psi.Arguments = "-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File \"" + serverPs1 + "\" -AppWindow";
                psi.WorkingDirectory = baseDir;
                psi.WindowStyle = ProcessWindowStyle.Hidden;
                psi.CreateNoWindow = true;
                psi.UseShellExecute = false;
                Process.Start(psi);
            }
            catch (Exception ex)
            {
                MessageBox.Show("启动失败: " + ex.Message, "AI-Env-Shield", MessageBoxButtons.OK, MessageBoxIcon.Error);
            }
        }

        static bool IsAdministrator()
        {
            using (var identity = WindowsIdentity.GetCurrent())
            {
                var principal = new WindowsPrincipal(identity);
                return principal.IsInRole(WindowsBuiltInRole.Administrator);
            }
        }

        static bool IsServerRunning()
        {
            try
            {
                var req = (HttpWebRequest)WebRequest.Create("http://127.0.0.1:18765/api/health");
                req.Timeout = 1000;
                using (var resp = (HttpWebResponse)req.GetResponse())
                {
                    return resp.StatusCode == HttpStatusCode.OK;
                }
            }
            catch { return false; }
        }

        static void OpenAppWindow(string url)
        {
            string[] browsers = new string[]
            {
                @"C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe",
                @"C:\Program Files\Microsoft\Edge\Application\msedge.exe",
                @"C:\Program Files\Google\Chrome\Application\chrome.exe"
            };
            foreach (string b in browsers)
            {
                if (File.Exists(b))
                {
                    Process.Start(b, "--app=" + url + " --window-size=1120,760");
                    return;
                }
            }
            Process.Start(url);
        }
    }
}
