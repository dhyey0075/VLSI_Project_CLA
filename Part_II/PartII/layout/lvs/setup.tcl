catch {ignore class "-circuit1 c"}
catch {ignore class "-circuit2 c"}
permute default
property default
foreach dev {CMOSN CMOSP} {
  foreach c {-circuit1 -circuit2} {
    catch {property "$c $dev" parallel enable}
    catch {property "$c $dev" remove as ad ps pd}
    catch {property "$c $dev" tolerance {w 0.01} {l 0.01}}
  }
}
