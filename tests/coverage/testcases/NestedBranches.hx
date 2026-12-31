package coverage.testcases;

import coverage.testee.ICoverageTestee;

class NestedBranches implements ICoverageTestee
{
  public function new()
  {
  }

  function nested(outer:Bool, inner:Bool)
  {
    if (outer)
    {
      doNothing();
      if (inner)
      {
        doNothing();
      }
      doNothing();
    }
  }

  function loop()
  {
    for (i in 0...3)
    {
      doNothing();
    }
  }

  function notCalled()
  {
    doNothing();
  }

  function doNothing()
  {
  }

  public function run()
  {
    nested(true, false);
    loop();
  }
}
