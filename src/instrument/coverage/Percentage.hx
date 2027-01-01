package instrument.coverage;

class Percentage
{
  /**
   * @return percentage of covered items rounded down to two decimal places, `0` if there are no items
   */
  public static function calc(covered:Int, count:Int):Float
  {
    if (count <= 0)
    {
      return 0;
    }
    // multiplying integers would overflow in large projects
    return Math.floor(10000.0 * covered / count) / 100;
  }
}
