package issues.testcases;

class ScriptOverride
{
  var script:Any = null;

  public function new()
  {
  }

  static function main()
  {
    new ScriptOverride().destroy();
  }

  function destroy()
  {
    if (script != null) return cast callScript(script);
    else
    {
      return release();
    }
  }

  static function callScript(script:Any):Dynamic
  {
    return null;
  }

  static function release():Void
  {
    trace("released");
  }
}
