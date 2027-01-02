package issues;

import issues.ProgramRunner.ProgramResult;
import utest.Assert;

/**
 * which code counts as covered, and if there is a report at all
 */
class TestCoverageIssues extends CoverageTestCase
{
  public function testNullCoalescingAssignment()
  {
    assertMissingBranch("never assigned");
  }

  public function testCaseGuard()
  {
    assertMissingBranch("never false");
  }

  public function testArgumentsOfInlineCall()
  {
    assertMissingBranch("never two");
  }
}
