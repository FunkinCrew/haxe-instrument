package issues.testcases;

class ProfilerFilters
{
  static function main()
  {
    included();
    excluded();
    ignored();
    ProfilerFiltersIgnored.run();
  }

  static function included()
  {
  }

  static function excluded()
  {
  }

  @:ignoreProfiler
  static function ignored()
  {
  }
}

@:ignoreProfiler
class ProfilerFiltersIgnored
{
  public static function run()
  {
  }
}
