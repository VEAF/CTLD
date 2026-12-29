# TOOLING-AA-SHIPPED-GUARD - Do not forget the copies of the CTLD AA templates

Status: implemented

ctld-tools 2.4.0 copied the CTLD AA templates into the mission maker's folder. Such a copy is recognised because it
equals the CTLD template. A version that changes a CTLD template must first recognise the previous one, or every old
copy becomes "my template", which always wins. A test records the templates as delivered and fails on any change.

No recognition of previous versions is written now: none exists yet.
