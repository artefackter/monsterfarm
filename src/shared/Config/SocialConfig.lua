-- Top farmers board, champion statue and friend invites.
return {
 Board={
  Store="GrowAMonster_IncomeBoard_v3", -- OrderedDataStore: UserId -> best income per second ever reached (a new one
  -- with every progress reset - v2 on 2026-11-14, v3 on 2026-11-23 - so the old farms leave the table too)
  Fetch=50,WorldRows=10,
  FirstRefresh=5,Refresh=120,
  ProfileReread=600, -- how long an offline champion's best zombie is trusted before reading it again
  ChampionCandidates=3, -- if the #1 farmer has sold every zombie, the statue goes to the next one
  -- On the plaza, by its fence, in the one gap between two paths that has no stall: 22.5 degrees off the bridge's
  -- path, 53 from the middle (the group gift's box, when a group is set, stands in front of it). Till the night of
  -- 2026-11-28 it stood at (-49,0,-16) - where the pets' modelled stall then came.
  At=Vector3.new(20.3,0,-49),SignScale=Vector3.new(4,5,1.4),FaceAt=Vector3.new(0,0,0),
 },
 Statue={At=Vector3.new(0,0,0),FaceAt=Vector3.new(0,0,10),Scale=2.2,Tall=15,Gold="FFC62E",GoldDark="B97400"},
 Referral={
  Store="GrowAMonsterReferrals_v1", -- inviter_<UserId> -> {pending,total,friends}; the inviter may be on another server
  NewProfileSeconds=60, -- only a brand new player counts as invited
  PaySeconds=300, -- the inviter is paid once the friend has really played
  Poll=180,RetryAfter=60,Cap=10,
  Welcome={Grave="Stone",Count=1},Reward={Grave="Marble",Count=1},
 },
}
