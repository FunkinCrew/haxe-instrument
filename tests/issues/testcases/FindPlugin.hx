package issues.testcases;

class FindPlugin
{
  static function main()
  {
    var name:String = "issues.testcases.plugins.UnusedPlugin";
    Sys.println(Type.resolveClass(name) == null ? "missing" : "included");
  }
}
