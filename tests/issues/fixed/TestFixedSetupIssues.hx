package issues.fixed;

import issues.ProgramRunner;
import issues.SetupTestCase;
import sys.FileSystem;
import utest.Assert;

class TestFixedSetupIssues extends SetupTestCase
{
  public function testAbsoluteReportPath()
  {
    var folder:String = FileSystem.absolutePath(ProgramRunner.OUTPUT_FOLDER).replace("\\", "/");
    var fileName:String = '$folder/absolute.info';
    if (FileSystem.exists(fileName))
    {
      FileSystem.deleteFile(fileName);
    }
    ProgramRunner.run("SlowCall", ProgramRunner.instrument("coverage", "SlowCall").concat(["-D", 'coverage-lcov-reporter=$fileName']));
    Assert.isTrue(FileSystem.exists(fileName));
  }
}
