package issues.fixed;

import issues.CoverageTestCase;
import issues.ProgramRunner;
import utest.Assert;

class TestFixedCoverageIssues extends CoverageTestCase
{
  public function testMacroFunctionsAreNotCounted()
  {
    Assert.notContains('${ProgramRunner.lineOf("MacroFunction", "macro")}: field makeValue not covered', ProgramRunner.getMissingCoverage("MacroFunction"));
  }
}
