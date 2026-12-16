-- The AAQ 1 golden vectors, copied from docs/design/asap-plan.md Appendix B. Its reference encoder wrote the lines and an
-- independent Python codec re-derived them, so they are the spec, never our own output. The companion's own tests (DC1)
-- hold the same three.
return {
  G1 = {
    name = "G1, an empty tank",
    payload = { v = 1, seq = 1, savedAt = 1795000000, clockOffset = 0, addon = "dev", tank = { capacity = 12 },
      residents = {} },
    line = "!AAQ:1!eyJhZGRvbiI6ImRldiIsImNsb2NrT2Zmc2V0IjowLCJyZXNpZGVudHMiOltdLCJzYXZlZEF0IjoxNzk1MDAwMDAwLCJzZXEiOj"
      .. "EsInRhbmsiOnsiY2FwYWNpdHkiOjEyfSwidiI6MX0=!b84d1fdc",
  },
  G2 = {
    name = "G2, two fish",
    payload = { v = 1, seq = 7, savedAt = 1795000123, clockOffset = -3, addon = "v0.1.0-beta1", tank = { capacity = 12 },
      residents = { { item = 6291, q = 1, style = "midwater" }, { item = 6358, q = 2, style = "darter" } } },
    line = "!AAQ:1!eyJhZGRvbiI6InYwLjEuMC1iZXRhMSIsImNsb2NrT2Zmc2V0IjotMywicmVzaWRlbnRzIjpbeyJpdGVtIjo2MjkxLCJxIjoxLCJz"
      .. "dHlsZSI6Im1pZHdhdGVyIn0seyJpdGVtIjo2MzU4LCJxIjoyLCJzdHlsZSI6ImRhcnRlciJ9XSwic2F2ZWRBdCI6MTc5NTAwMDEyMywic2Vx"
      .. "Ijo3LCJ0YW5rIjp7ImNhcGFjaXR5IjoxMn0sInYiOjF9!66d8390a",
  },
  -- The addon string is q, a double quote, a backslash, a newline, a tab, U+0001, a slash and e-acute (UTF-8 C3 A9).
  G3 = {
    name = "G3, escapes and numbers past 2^31",
    payload = { v = 1, seq = 4294967296, savedAt = 2147483648, clockOffset = -2147483649, addon = "q\"\\\n\t\1/\195\169",
      tank = { capacity = 12, _x = true, Zed = false }, residents = {} },
    line = "!AAQ:1!eyJhZGRvbiI6InFcIlxcXG5cdFx1MDAwMS/DqSIsImNsb2NrT2Zmc2V0IjotMjE0NzQ4MzY0OSwicmVzaWRlbnRzIjpbXSwic2F2"
      .. "ZWRBdCI6MjE0NzQ4MzY0OCwic2VxIjo0Mjk0OTY3Mjk2LCJ0YW5rIjp7IlplZCI6ZmFsc2UsIl94Ijp0cnVlLCJjYXBhY2l0eSI6MTJ9LCJ2"
      .. "IjoxfQ==!627c3033",
  },
}
