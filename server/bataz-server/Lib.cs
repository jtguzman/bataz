// Lib.cs — Bataz SpacetimeDB Server Module
// All tables and reducers for the Bataz 1v1 card-driven strategy game.
// Deploy: spacetime publish -s maincloud bataz
// Generate bindings: spacetime generate --lang typescript --out-dir res://network/module_bindings --project-path .

using SpacetimeDB;
using System;
using System.Collections.Generic;
using System.Linq;

// ═══════════════════════════════════════════════════════════
// Tables
// ═══════════════════════════════════════════════════════════

/// One row per match. Public (both clients can read).
[SpacetimeDB.Table(Name = "game", Public = true)]
public partial struct Game
{
    [SpacetimeDB.PrimaryKey, SpacetimeDB.AutoInc]
    public uint GameId;

    public string JoinCode;      // 6-char uppercase alphanumeric
    public Identity Player1;
    public Identity Player2;

    /// "WAITING" | "PLACEMENT_P1" | "PLACEMENT_P2" | "PLAYING" | "GAME_OVER"
    public string State;

    public int CurrentPlayer;    // 1 or 2
    /// "PLAY_CARD" | "RESOLVE_MOVEMENT" | "RESOLVE_ATTACK" | "RESOLVE_DEFENSE" | "END"
    public string Phase;
    public int MovementPoints;
    public int Winner;           // 0 = nobody yet, 1 or 2 when game over
}

/// One row per living pawn. Public.
[SpacetimeDB.Table(Name = "pawn", Public = true)]
public partial struct Pawn
{
    [SpacetimeDB.PrimaryKey, SpacetimeDB.AutoInc]
    public uint PawnId;

    public uint GameId;
    public int  Team;    // 1 or 2
    public int  Col;
    public int  Row;
    public bool Placed;  // false during placement phase, true when game starts
}

/// One row per card in a player's hand. Private (not Public).
[SpacetimeDB.Table(Name = "card_hand")]
public partial struct CardHand
{
    [SpacetimeDB.PrimaryKey, SpacetimeDB.AutoInc]
    public uint CardId;

    public uint   GameId;
    public int    Player;      // 1 or 2
    public int    SlotIndex;   // 0–3
    public string CardType;    // "MOVEMENT" | "ATTACK" | "DEFENSE"
}

/// Server-side deck; draw/discard piles stored as CSV. Public counts, private pile content via CSV.
[SpacetimeDB.Table(Name = "deck_state", Public = true)]
public partial struct DeckState
{
    [SpacetimeDB.PrimaryKey]
    public uint GameId;

    public int    DrawPileCount;
    public int    DiscardPileCount;
    public string LastDiscardType;   // color hint for HUD
    public string DrawPileData;      // CSV: "MOVEMENT,ATTACK,DEFENSE,..."
    public string DiscardPileData;   // CSV
}

/// Exists only while an attack awaits a defense response. Public.
[SpacetimeDB.Table(Name = "pending_attack", Public = true)]
public partial struct PendingAttack
{
    [SpacetimeDB.PrimaryKey]
    public uint GameId;

    public int    AttackerCol;
    public int    AttackerRow;
    public int    DefenderCol;
    public int    DefenderRow;
    public int    AttackRoll;
    public int    DieSides;
    public string DieLabel;
}

/// Append-only turn history. Public.
[SpacetimeDB.Table(Name = "event_log", Public = true)]
public partial struct EventLog
{
    [SpacetimeDB.PrimaryKey, SpacetimeDB.AutoInc]
    public ulong LogId;

    public uint               GameId;
    public SpacetimeDB.Timestamp At;
    public string             Text;
}

// ═══════════════════════════════════════════════════════════
// Helpers
// ═══════════════════════════════════════════════════════════

public static class DiceRoller
{
    /// Maps adjacent ally count → die sides  (0→d4, 1→d6, 2→d8, 3→d10, 4→d12, 5+→d20)
    public static int GetDieSides(int adjacentAllies) => adjacentAllies switch
    {
        0 => 4,
        1 => 6,
        2 => 8,
        3 => 10,
        4 => 12,
        _ => 20,
    };

    public static int Roll(Random rng, int sides) => rng.Next(1, sides + 1);
}

// ═══════════════════════════════════════════════════════════
// Reducers
// ═══════════════════════════════════════════════════════════

public static partial class Module
{
    // ── Lobby ──────────────────────────────────────────────

    [SpacetimeDB.Reducer]
    public static void CreateGame(ReducerContext ctx)
    {
        const string chars = "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789";
        var code = new string(Enumerable.Range(0, 6).Select(_ => chars[ctx.Rng.Next(chars.Length)]).ToArray());

        ctx.Db.Game.Insert(new Game
        {
            JoinCode      = code,
            Player1       = ctx.Sender,
            Player2       = default,
            State         = "WAITING",
            CurrentPlayer = 1,
            Phase         = "PLAY_CARD",
            MovementPoints = 0,
            Winner        = 0,
        });

        _Log(ctx, 0, $"Game created with code {code}");
    }

    [SpacetimeDB.Reducer]
    public static void JoinGame(ReducerContext ctx, string joinCode)
    {
        var game = ctx.Db.Game.Iter().FirstOrDefault(g => g.JoinCode == joinCode);
        if (game.GameId == 0) throw new Exception($"No game with code {joinCode}");
        if (game.State != "WAITING") throw new Exception("Game is not waiting for players");
        if (game.Player1 == ctx.Sender) throw new Exception("Cannot join your own game");

        game.Player2 = ctx.Sender;
        game.State   = "PLACEMENT_P1";
        ctx.Db.Game.GameId.Update(game);

        _Log(ctx, game.GameId, "Player 2 joined — Placement phase begins (P1)");
    }

    // ── Placement ──────────────────────────────────────────

    [SpacetimeDB.Reducer]
    public static void PlacePawn(ReducerContext ctx, uint gameId, int col, int row)
    {
        var game = ctx.Db.Game.GameId.Find(gameId) ?? throw new Exception("Game not found");
        _AssertGameState(ctx, game, "PLACEMENT_P1", "PLACEMENT_P2");

        var isP1 = game.Player1 == ctx.Sender;
        var isP2 = game.Player2 == ctx.Sender;
        if (!isP1 && !isP2) throw new Exception("Not a participant of this game");

        int team = isP1 ? 1 : 2;
        if (game.State == "PLACEMENT_P1" && team != 1) throw new Exception("Not Player 1's placement turn");
        if (game.State == "PLACEMENT_P2" && team != 2) throw new Exception("Not Player 2's placement turn");

        // Validate placement zone: P1 rows 5-7, P2 rows 0-2
        bool inZone = team == 1
            ? (row >= 5 && row <= 7 && col >= 0 && col < 8)
            : (row >= 0 && row <= 2 && col >= 0 && col < 8);
        if (!inZone) throw new Exception($"Cell ({col},{row}) is outside your placement zone");

        // Check not already occupied
        if (ctx.Db.Pawn.Iter().Any(p => p.GameId == gameId && p.Col == col && p.Row == row))
            throw new Exception($"Cell ({col},{row}) is already occupied");

        // Check max 8 pawns
        int existing = ctx.Db.Pawn.Iter().Count(p => p.GameId == gameId && p.Team == team);
        if (existing >= 8) throw new Exception("Already placed 8 pawns");

        ctx.Db.Pawn.Insert(new Pawn
        {
            GameId = gameId,
            Team   = team,
            Col    = col,
            Row    = row,
            Placed = false,
        });
    }

    [SpacetimeDB.Reducer]
    public static void RemovePlacementPawn(ReducerContext ctx, uint gameId, int col, int row)
    {
        var game = ctx.Db.Game.GameId.Find(gameId) ?? throw new Exception("Game not found");
        _AssertGameState(ctx, game, "PLACEMENT_P1", "PLACEMENT_P2");

        int team = game.Player1 == ctx.Sender ? 1 : game.Player2 == ctx.Sender ? 2 : 0;
        if (team == 0) throw new Exception("Not a participant of this game");

        var pawn = ctx.Db.Pawn.Iter()
            .FirstOrDefault(p => p.GameId == gameId && p.Team == team && p.Col == col && p.Row == row && !p.Placed);
        if (pawn.PawnId == 0) throw new Exception($"No unplaced pawn at ({col},{row}) for team {team}");

        ctx.Db.Pawn.PawnId.Delete(pawn.PawnId);
    }

    [SpacetimeDB.Reducer]
    public static void ConfirmPlacement(ReducerContext ctx, uint gameId)
    {
        var game = ctx.Db.Game.GameId.Find(gameId) ?? throw new Exception("Game not found");

        int team;
        if (game.State == "PLACEMENT_P1" && game.Player1 == ctx.Sender)
            team = 1;
        else if (game.State == "PLACEMENT_P2" && game.Player2 == ctx.Sender)
            team = 2;
        else
            throw new Exception("Not your placement turn");

        int count = ctx.Db.Pawn.Iter().Count(p => p.GameId == gameId && p.Team == team);
        if (count != 8) throw new Exception($"Must place exactly 8 pawns (currently {count})");

        if (team == 1)
        {
            game.State = "PLACEMENT_P2";
            ctx.Db.Game.GameId.Update(game);
            _Log(ctx, gameId, "P1 placement confirmed — P2 to place");
        }
        else
        {
            // P2 confirmed — game starts
            // Mark all pawns as Placed
            var allPawns = ctx.Db.Pawn.Iter().Where(p => p.GameId == gameId).ToList();
            foreach (var pawn in allPawns)
            {
                var updated = pawn;
                updated.Placed = true;
                ctx.Db.Pawn.PawnId.Update(updated);
            }

            game.State         = "PLAYING";
            game.Phase         = "PLAY_CARD";
            game.CurrentPlayer = 1;
            ctx.Db.Game.GameId.Update(game);

            _InitDeck(ctx, gameId);
            _DealHands(ctx, gameId);

            _Log(ctx, gameId, "Both players placed — game begins! P1 to play");
        }
    }

    // ── Gameplay ───────────────────────────────────────────

    [SpacetimeDB.Reducer]
    public static void PlayCard(ReducerContext ctx, uint gameId, int slotIndex)
    {
        var game = ctx.Db.Game.GameId.Find(gameId) ?? throw new Exception("Game not found");
        _AssertState(game, "PLAYING");
        _AssertPhase(game, "PLAY_CARD");
        _AssertCurrentPlayer(ctx, game);

        var card = ctx.Db.CardHand.Iter()
            .FirstOrDefault(c => c.GameId == gameId && c.Player == game.CurrentPlayer && c.SlotIndex == slotIndex);
        if (card.CardId == 0) throw new Exception($"No card at slot {slotIndex}");

        // Remove from hand; add to discard
        ctx.Db.CardHand.CardId.Delete(card.CardId);
        _DiscardCard(ctx, gameId, card.CardType);

        _Log(ctx, gameId, $"P{game.CurrentPlayer} played {card.CardType}");

        if (card.CardType == "MOVEMENT")
        {
            int roll = DiceRoller.Roll(ctx.Rng, 4);
            game.MovementPoints = roll;
            game.Phase          = "RESOLVE_MOVEMENT";
            ctx.Db.Game.GameId.Update(game);
            _Log(ctx, gameId, $"  Movement roll: 1d4 = {roll}");
        }
        else if (card.CardType == "ATTACK")
        {
            game.Phase = "RESOLVE_ATTACK";
            ctx.Db.Game.GameId.Update(game);
        }
        else
        {
            throw new Exception("Defense cards cannot be played proactively");
        }
    }

    [SpacetimeDB.Reducer]
    public static void DiscardAndPass(ReducerContext ctx, uint gameId)
    {
        var game = ctx.Db.Game.GameId.Find(gameId) ?? throw new Exception("Game not found");
        _AssertState(game, "PLAYING");
        _AssertPhase(game, "PLAY_CARD");
        _AssertCurrentPlayer(ctx, game);

        // Discard all cards in hand
        var hand = ctx.Db.CardHand.Iter()
            .Where(c => c.GameId == gameId && c.Player == game.CurrentPlayer)
            .ToList();
        foreach (var c in hand)
        {
            ctx.Db.CardHand.CardId.Delete(c.CardId);
            _DiscardCard(ctx, gameId, c.CardType);
        }

        // Draw 4 new cards
        for (int i = 0; i < 4; i++)
            _DrawCard(ctx, game.CurrentPlayer, gameId);

        game.Phase = "END";
        ctx.Db.Game.GameId.Update(game);
        _Log(ctx, gameId, $"P{game.CurrentPlayer} discarded and passed");
    }

    [SpacetimeDB.Reducer]
    public static void MovePawn(ReducerContext ctx, uint gameId, int fromCol, int fromRow, int toCol, int toRow)
    {
        var game = ctx.Db.Game.GameId.Find(gameId) ?? throw new Exception("Game not found");
        _AssertState(game, "PLAYING");
        _AssertPhase(game, "RESOLVE_MOVEMENT");
        _AssertCurrentPlayer(ctx, game);
        if (game.MovementPoints <= 0) throw new Exception("No movement points remaining");

        int team = game.CurrentPlayer;

        // Validate king-move: 1 square in any direction
        int dx = Math.Abs(toCol - fromCol), dy = Math.Abs(toRow - fromRow);
        if (dx > 1 || dy > 1 || (dx == 0 && dy == 0))
            throw new Exception("Pawns move 1 square in any direction (king-move)");
        if (toCol < 0 || toCol > 7 || toRow < 0 || toRow > 7)
            throw new Exception("Target cell out of bounds");

        var pawn = ctx.Db.Pawn.Iter()
            .FirstOrDefault(p => p.GameId == gameId && p.Col == fromCol && p.Row == fromRow && p.Team == team);
        if (pawn.PawnId == 0) throw new Exception($"No friendly pawn at ({fromCol},{fromRow})");

        // Target must not be occupied by a friendly pawn
        bool targetOccupied = ctx.Db.Pawn.Iter()
            .Any(p => p.GameId == gameId && p.Col == toCol && p.Row == toRow && p.Team == team);
        if (targetOccupied) throw new Exception("Cannot move onto a friendly pawn");

        var updated = pawn;
        updated.Col = toCol;
        updated.Row = toRow;
        ctx.Db.Pawn.PawnId.Update(updated);

        game.MovementPoints--;
        if (game.MovementPoints == 0)
            game.Phase = "END";
        ctx.Db.Game.GameId.Update(game);

        _Log(ctx, gameId, $"  P{team} moved ({fromCol},{fromRow}) → ({toCol},{toRow}) [{game.MovementPoints} pts left]");

        if (game.Phase == "END")
            _DrawCard(ctx, game.CurrentPlayer, gameId);
    }

    [SpacetimeDB.Reducer]
    public static void DoneMoving(ReducerContext ctx, uint gameId)
    {
        var game = ctx.Db.Game.GameId.Find(gameId) ?? throw new Exception("Game not found");
        _AssertState(game, "PLAYING");
        _AssertPhase(game, "RESOLVE_MOVEMENT");
        _AssertCurrentPlayer(ctx, game);

        _DrawCard(ctx, game.CurrentPlayer, gameId);
        game.MovementPoints = 0;
        game.Phase          = "END";
        ctx.Db.Game.GameId.Update(game);
    }

    [SpacetimeDB.Reducer]
    public static void DeclareAttack(
        ReducerContext ctx, uint gameId,
        int attackerCol, int attackerRow,
        int defenderCol, int defenderRow)
    {
        var game = ctx.Db.Game.GameId.Find(gameId) ?? throw new Exception("Game not found");
        _AssertState(game, "PLAYING");
        _AssertPhase(game, "RESOLVE_ATTACK");
        _AssertCurrentPlayer(ctx, game);

        int team    = game.CurrentPlayer;
        int enemy   = team == 1 ? 2 : 1;

        // Validate attacker belongs to current player
        var attacker = ctx.Db.Pawn.Iter()
            .FirstOrDefault(p => p.GameId == gameId && p.Col == attackerCol && p.Row == attackerRow && p.Team == team);
        if (attacker.PawnId == 0) throw new Exception("No friendly pawn at attacker position");

        // Validate defender is an enemy
        var defender = ctx.Db.Pawn.Iter()
            .FirstOrDefault(p => p.GameId == gameId && p.Col == defenderCol && p.Row == defenderRow && p.Team == enemy);
        if (defender.PawnId == 0) throw new Exception("No enemy pawn at defender position");

        // Validate adjacency (king-distance = 1)
        if (Math.Abs(attackerCol - defenderCol) > 1 || Math.Abs(attackerRow - defenderRow) > 1)
            throw new Exception("Attacker must be adjacent to defender");

        int allies    = _CountAdjacent(ctx, gameId, attackerCol, attackerRow, team);
        int dieSides  = DiceRoller.GetDieSides(allies);
        int roll      = DiceRoller.Roll(ctx.Rng, dieSides);
        string label  = $"1d{dieSides}";

        ctx.Db.PendingAttack.Insert(new PendingAttack
        {
            GameId      = gameId,
            AttackerCol = attackerCol,
            AttackerRow = attackerRow,
            DefenderCol = defenderCol,
            DefenderRow = defenderRow,
            AttackRoll  = roll,
            DieSides    = dieSides,
            DieLabel    = label,
        });

        game.Phase = "RESOLVE_DEFENSE";
        ctx.Db.Game.GameId.Update(game);

        _Log(ctx, gameId, $"  P{team} attacks ({defenderCol},{defenderRow}) with {label}={roll}");
    }

    [SpacetimeDB.Reducer]
    public static void PlayDefense(ReducerContext ctx, uint gameId, int slotIndex)
    {
        var game = ctx.Db.Game.GameId.Find(gameId) ?? throw new Exception("Game not found");
        _AssertState(game, "PLAYING");
        _AssertPhase(game, "RESOLVE_DEFENSE");

        int defender = game.CurrentPlayer == 1 ? 2 : 1;
        var defenderIdentity = defender == 1 ? game.Player1 : game.Player2;
        if (ctx.Sender != defenderIdentity) throw new Exception("Only the defender can play a defense card");

        var pa = ctx.Db.PendingAttack.GameId.Find(gameId) ?? throw new Exception("No pending attack");

        var card = ctx.Db.CardHand.Iter()
            .FirstOrDefault(c => c.GameId == gameId && c.Player == defender && c.SlotIndex == slotIndex);
        if (card.CardId == 0 || card.CardType != "DEFENSE")
            throw new Exception("No defense card at that slot");

        ctx.Db.CardHand.CardId.Delete(card.CardId);
        _DiscardCard(ctx, gameId, card.CardType);

        int allies   = _CountAdjacent(ctx, gameId, pa.DefenderCol, pa.DefenderRow, defender);
        int defSides = DiceRoller.GetDieSides(allies);
        int defRoll  = DiceRoller.Roll(ctx.Rng, defSides);

        bool survives = defRoll >= pa.AttackRoll;

        string outcome = survives ? "Blocked!" : "Hit!";
        _Log(ctx, gameId, $"  P{defender} defends: {pa.DieLabel}={pa.AttackRoll} vs 1d{defSides}={defRoll} → {outcome}");

        ctx.Db.PendingAttack.GameId.Delete(gameId);

        if (!survives)
            _RemovePawn(ctx, gameId, pa.DefenderCol, pa.DefenderRow);

        // Attacker draws; defender draws (played a card)
        _DrawCard(ctx, game.CurrentPlayer, gameId);
        _DrawCard(ctx, defender, gameId);

        game.Phase = "END";
        ctx.Db.Game.GameId.Update(game);

        _CheckWin(ctx, gameId);
    }

    [SpacetimeDB.Reducer]
    public static void PassDefense(ReducerContext ctx, uint gameId)
    {
        var game = ctx.Db.Game.GameId.Find(gameId) ?? throw new Exception("Game not found");
        _AssertState(game, "PLAYING");
        _AssertPhase(game, "RESOLVE_DEFENSE");

        int defender = game.CurrentPlayer == 1 ? 2 : 1;
        var defenderIdentity = defender == 1 ? game.Player1 : game.Player2;
        if (ctx.Sender != defenderIdentity) throw new Exception("Only the defender can pass defense");

        var pa = ctx.Db.PendingAttack.GameId.Find(gameId) ?? throw new Exception("No pending attack");

        _Log(ctx, gameId, $"  P{defender} passed defense: {pa.DieLabel}={pa.AttackRoll} → Hit! (undefended)");

        ctx.Db.PendingAttack.GameId.Delete(gameId);
        _RemovePawn(ctx, gameId, pa.DefenderCol, pa.DefenderRow);

        // Attacker draws only
        _DrawCard(ctx, game.CurrentPlayer, gameId);

        game.Phase = "END";
        ctx.Db.Game.GameId.Update(game);

        _CheckWin(ctx, gameId);
    }

    [SpacetimeDB.Reducer]
    public static void EndTurn(ReducerContext ctx, uint gameId)
    {
        var game = ctx.Db.Game.GameId.Find(gameId) ?? throw new Exception("Game not found");
        _AssertState(game, "PLAYING");
        _AssertPhase(game, "END");
        _AssertCurrentPlayer(ctx, game);

        game.CurrentPlayer = game.CurrentPlayer == 1 ? 2 : 1;
        game.Phase         = "PLAY_CARD";
        ctx.Db.Game.GameId.Update(game);

        _Log(ctx, gameId, $"--- P{game.CurrentPlayer}'s turn ---");
    }

    // ═══════════════════════════════════════════════════════════
    // Private helpers
    // ═══════════════════════════════════════════════════════════

    private static void _InitDeck(ReducerContext ctx, uint gameId)
    {
        var cards = new List<string>();
        for (int i = 0; i < 10; i++) { cards.Add("MOVEMENT"); cards.Add("ATTACK"); cards.Add("DEFENSE"); }

        // Fisher-Yates shuffle using server RNG
        for (int i = cards.Count - 1; i > 0; i--)
        {
            int j = ctx.Rng.Next(i + 1);
            (cards[i], cards[j]) = (cards[j], cards[i]);
        }

        ctx.Db.DeckState.Insert(new DeckState
        {
            GameId          = gameId,
            DrawPileCount   = cards.Count,
            DiscardPileCount = 0,
            LastDiscardType  = "",
            DrawPileData    = string.Join(",", cards),
            DiscardPileData = "",
        });
    }

    private static void _DealHands(ReducerContext ctx, uint gameId)
    {
        for (int player = 1; player <= 2; player++)
            for (int i = 0; i < 4; i++)
                _DrawCard(ctx, player, gameId);
    }

    private static void _DrawCard(ReducerContext ctx, int player, uint gameId)
    {
        var deck = ctx.Db.DeckState.GameId.Find(gameId) ?? throw new Exception("Deck not initialised");

        var draw = string.IsNullOrEmpty(deck.DrawPileData)
            ? Array.Empty<string>()
            : deck.DrawPileData.Split(',');

        // Reshuffle discard into draw pile if empty
        if (draw.Length == 0)
        {
            if (string.IsNullOrEmpty(deck.DiscardPileData))
                return; // no cards left at all

            var discard = deck.DiscardPileData.Split(',').ToList();
            for (int i = discard.Count - 1; i > 0; i--)
            {
                int j = ctx.Rng.Next(i + 1);
                (discard[i], discard[j]) = (discard[j], discard[i]);
            }
            draw = discard.ToArray();
            deck.DiscardPileData = "";
        }

        string cardType = draw[0];
        var remaining   = draw.Skip(1).ToArray();

        // Assign next available slot index in hand
        var hand        = ctx.Db.CardHand.Iter().Where(c => c.GameId == gameId && c.Player == player).ToList();
        int nextSlot    = 0;
        while (hand.Any(c => c.SlotIndex == nextSlot)) nextSlot++;

        ctx.Db.CardHand.Insert(new CardHand
        {
            GameId    = gameId,
            Player    = player,
            SlotIndex = nextSlot,
            CardType  = cardType,
        });

        deck.DrawPileData    = string.Join(",", remaining);
        deck.DrawPileCount   = remaining.Length;
        deck.DiscardPileCount = string.IsNullOrEmpty(deck.DiscardPileData)
            ? 0
            : deck.DiscardPileData.Split(',').Length;
        ctx.Db.DeckState.GameId.Update(deck);
    }

    private static void _DiscardCard(ReducerContext ctx, uint gameId, string cardType)
    {
        var deck = ctx.Db.DeckState.GameId.Find(gameId);
        if (deck is null) return;
        var d = deck.Value;
        d.DiscardPileData    = string.IsNullOrEmpty(d.DiscardPileData)
            ? cardType
            : d.DiscardPileData + "," + cardType;
        d.DiscardPileCount   = d.DiscardPileData.Split(',').Length;
        d.LastDiscardType    = cardType;
        ctx.Db.DeckState.GameId.Update(d);
    }

    private static void _RemovePawn(ReducerContext ctx, uint gameId, int col, int row)
    {
        var pawn = ctx.Db.Pawn.Iter()
            .FirstOrDefault(p => p.GameId == gameId && p.Col == col && p.Row == row);
        if (pawn.PawnId == 0) return;
        ctx.Db.Pawn.PawnId.Delete(pawn.PawnId);
    }

    private static void _CheckWin(ReducerContext ctx, uint gameId)
    {
        int p1Count = ctx.Db.Pawn.Iter().Count(p => p.GameId == gameId && p.Team == 1);
        int p2Count = ctx.Db.Pawn.Iter().Count(p => p.GameId == gameId && p.Team == 2);

        if (p1Count <= 0 || p2Count <= 0)
        {
            var game = ctx.Db.Game.GameId.Find(gameId) ?? return;
            int winner = p1Count <= 0 ? 2 : 1;
            game.State  = "GAME_OVER";
            game.Winner = winner;
            ctx.Db.Game.GameId.Update(game);
            _Log(ctx, gameId, $"🏆 Player {winner} wins!");
        }
    }

    private static int _CountAdjacent(ReducerContext ctx, uint gameId, int col, int row, int team)
    {
        int count = 0;
        for (int dc = -1; dc <= 1; dc++)
        for (int dr = -1; dr <= 1; dr++)
        {
            if (dc == 0 && dr == 0) continue;
            if (ctx.Db.Pawn.Iter().Any(p =>
                    p.GameId == gameId && p.Col == col + dc && p.Row == row + dr && p.Team == team))
                count++;
        }
        return count;
    }

    private static void _Log(ReducerContext ctx, uint gameId, string text)
    {
        ctx.Db.EventLog.Insert(new EventLog
        {
            GameId = gameId,
            At     = ctx.Timestamp,
            Text   = text,
        });
    }

    // ── Validation helpers ──────────────────────────────────

    private static void _AssertState(Game game, string expected)
    {
        if (game.State != expected)
            throw new Exception($"Expected game state {expected}, got {game.State}");
    }

    private static void _AssertGameState(ReducerContext ctx, Game game, params string[] allowed)
    {
        if (!allowed.Contains(game.State))
            throw new Exception($"Expected game state {string.Join(" or ", allowed)}, got {game.State}");
    }

    private static void _AssertPhase(Game game, string expected)
    {
        if (game.Phase != expected)
            throw new Exception($"Expected phase {expected}, got {game.Phase}");
    }

    private static void _AssertCurrentPlayer(ReducerContext ctx, Game game)
    {
        var expected = game.CurrentPlayer == 1 ? game.Player1 : game.Player2;
        if (ctx.Sender != expected)
            throw new Exception("Not your turn");
    }
}
