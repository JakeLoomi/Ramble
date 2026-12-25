@echo off
rem Builds Ramble.exe with the C# compiler that ships with Windows. Nothing to install.
cd /d "%~dp0"
set NET=%WINDIR%\Microsoft.NET\Framework64\v4.0.30319
"%NET%\csc.exe" /nologo /target:winexe /platform:x64 /optimize+ /out:Ramble.exe ^
  /win32icon:assets\ramble.ico /res:assets\ramble.ico,ramble.ico /res:Ramble.xaml,Ramble.xaml ^
  /res:shared\app.json,app.json /res:shared\prompts.json,prompts.json /res:shared\rules.json,rules.json /res:shared\languages.json,languages.json /res:shared\examples.json,examples.json ^
  /lib:"%NET%\WPF" /r:PresentationCore.dll /r:PresentationFramework.dll /r:WindowsBase.dll /r:System.Xaml.dll ^
  /r:UIAutomationTypes.dll /r:System.Net.Http.dll /r:System.Web.Extensions.dll /r:System.Security.dll Ramble.cs
if errorlevel 1 exit /b 1
echo Built Ramble.exe
