-- Who may use the admin commands in the live game (PetDebug.server; owner, 2026-11-23: "an admin panel, or teach
-- me the console commands, so that a player can be given resources, weapons and so on"): the experience's owner
-- always (when it belongs to a user, not a group), and the accounts listed here by user id.
-- Granted (owner, 2026-11-29: "add a way to give admin to another player"): the accounts the owner gave the
-- commands to from inside the game - "/a admin nick", "/a unadmin nick" (PetDebug.server keeps the list in a
-- DataStore and fills this table on the server; on a client it stays empty, and nothing there depends on it).
-- Only an owner gives and takes: the experience's own, or an account listed in UserIds.
local A={UserIds={11935827585},Granted={}}
function A.Owner(player)
 if game.CreatorType==Enum.CreatorType.User and player.UserId==game.CreatorId then return true end
 return table.find(A.UserIds,player.UserId)~=nil
end
function A.Is(player)
 return A.Owner(player) or A.Granted[player.UserId]==true
end
return A
