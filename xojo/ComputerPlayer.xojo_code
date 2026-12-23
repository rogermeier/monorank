#tag Class
Protected Class ComputerPlayer
Inherits Thread
	#tag Event
		Sub Run()
		  ChooseMove
		  IsDone = True
		End Sub
	#tag EndEvent


	#tag Method, Flags = &h0, Description = 50726570617265732061207365617263682E207365656E20636F756E747320686F77206F6674656E206561636820706F736974696F6E20686173206F636375727265642C2062792047616D65506F736974696F6E2E4B65792E
		Sub Constructor(position As GamePosition, seen As Dictionary, maxDepth As Integer, timeLimitMS As Integer, noise As Double)
		  // maxDepth is how many moves to look ahead, counting both sides.
		  // timeLimitMS is in milliseconds, and 0 means no limit.
		  // noise is the most random points to add to each move's score. It varies
		  // the games and makes the easier levels easier.
		  mPosition = position.Clone
		  mSeen = seen.Clone
		  mMaxDepth = maxDepth
		  mTimeLimit = timeLimitMS * 1000.0
		  mNoise = noise
		End Sub
	#tag EndMethod

	#tag Method, Flags = &h0, Description = 54656C6C73207468652073656172636820746F206769766520757020617320736F6F6E2061732069742063616E2E
		Sub Cancel()
		  mStopped = True
		End Sub
	#tag EndMethod

	#tag Method, Flags = &h0, Description = 46696E6473207468652062657374206D6F766520616E642073746F72657320697420696E20426573744D6F76652E
		Sub ChooseMove()
		  If mTimeLimit > 0 Then mDeadline = System.Microseconds + mTimeLimit
		  
		  Var ranked() As Integer = mPosition.LegalMoves
		  If ranked.Count = 0 Then Return
		  BestMove = ranked(0)
		  
		  // Search 1 move ahead, then 2, then 3 and so on. Each round starts with
		  // the best move of the one before, and if time runs out we still have the
		  // answer from the last complete round.
		  Var scores() As Double
		  Var totals() As Double
		  For depth As Integer = 1 To mMaxDepth
		    Var alpha As Double = -kInfinity
		    scores.RemoveAll
		    totals.RemoveAll
		  
		    For Each packedMove As Integer In ranked
		      Var undoInfo As Integer = mPosition.MakeMove(packedMove)
		      Var timesSeen As Integer = mSeen.Lookup(mPosition.Key, 0)
		      Var luck As Double = 0
		      If mNoise > 0 Then luck = System.Random.Number * mNoise
		  
		      // A position that comes up for the third time is a draw, which is 0.
		      Var score As Double = 0
		      If timesSeen < 2 Then
		        // Moves within mNoise of the best need a true score, because luck
		        // might still put them first.
		        score = -Search(depth - 1, -kInfinity, -(alpha - mNoise), 1, kCaptureDepth)
		        // Discourage going back to an earlier position.
		        If timesSeen > 0 And Abs(score) < Engine.kMateScore / 2 Then score = score - 60
		      End If
		  
		      mPosition.UnmakeMove(packedMove, undoInfo)
		      If mStopped Then Return
		  
		      scores.Add(score)
		      totals.Add(score + luck)
		      If score > alpha Then alpha = score
		    Next
		  
		    SortDescending(ranked, scores, totals)
		    BestMove = ranked(0)
		    BestScore = scores(0)
		    DepthReached = depth
		  
		    // Stop early at a forced win or loss.
		    If Abs(BestScore) > Engine.kMateScore / 2 Then Return
		  Next
		End Sub
	#tag EndMethod

	#tag Method, Flags = &h21, Description = 536F72747320746865206D6F76657320616E642074686569722073636F72657320627920746F74616C2C20626573742066697273742E
		Private Sub SortDescending(moves() As Integer, scores() As Double, totals() As Double)
		  For i As Integer = 1 To moves.LastIndex
		    Var packedMove As Integer = moves(i)
		    Var score As Double = scores(i)
		    Var total As Double = totals(i)
		    Var j As Integer = i - 1
		    While j >= 0
		      If totals(j) >= total Then Exit
		      moves(j + 1) = moves(j)
		      scores(j + 1) = scores(j)
		      totals(j + 1) = totals(j)
		      j = j - 1
		    Wend
		    moves(j + 1) = packedMove
		    scores(j + 1) = score
		    totals(j + 1) = total
		  Next
		End Sub
	#tag EndMethod

	#tag Method, Flags = &h21, Description = 50757473206361707475726573206F662076616C7561626C65207069656365732066697273742E20547279696E67207374726F6E67206D6F766573206669727374206C657473207468652073656172636820736B6970206D6F7265206F6620746865207765616B206F6E65732E
		Private Sub SortByCapture(moves() As Integer)
		  Var gains() As Integer
		  For Each packedMove As Integer In moves
		    gains.Add(Engine.PieceValue(Engine.KindOf(mPosition.Board(Engine.MoveTarget(packedMove)))))
		  Next
		  
		  For i As Integer = 1 To moves.LastIndex
		    Var packedMove As Integer = moves(i)
		    Var gain As Integer = gains(i)
		    Var j As Integer = i - 1
		    While j >= 0
		      If gains(j) >= gain Then Exit
		      moves(j + 1) = moves(j)
		      gains(j + 1) = gains(j)
		      j = j - 1
		    Wend
		    moves(j + 1) = packedMove
		    gains(j + 1) = gain
		  Next
		End Sub
	#tag EndMethod

	#tag Method, Flags = &h21, Description = 4A75646765732074686520706F736974696F6E20776974686F7574206C6F6F6B696E672061686561642E20506F73697469766520697320676F6F6420666F7220746865207369646520746F206D6F76652E
		Private Function Evaluate() As Double
		  Var side As Integer = mPosition.SideToMove
		  Var score As Double = 0 // from White's point of view until the last line
		  
		  // Material on the board, with 5 points for each square a pawn has come
		  // from its own end of the board.
		  For i As Integer = 0 To Engine.kLastSquare
		    Var piece As Integer = mPosition.Board(i)
		    If piece > 0 Then
		      score = score + Engine.PieceValue(piece)
		      If piece = Engine.kPawn Then score = score + 5 * i
		    ElseIf piece < 0 Then
		      score = score - Engine.PieceValue(-piece)
		      If -piece = Engine.kPawn Then score = score - 5 * (Engine.kLastSquare - i)
		    End If
		  Next
		  
		  // A piece in reserve counts 10% extra, since it can land anywhere.
		  For kind As Integer = Engine.kPawn To Engine.kRook
		    Var lead As Integer = mPosition.Reserve(0, kind) - mPosition.Reserve(1, kind)
		    score = score + lead * Engine.PieceValue(kind) * 1.1
		  Next
		  
		  // Freedom to move: 3 points for each move more than the opponent has.
		  Var myMoves() As Integer = mPosition.GenerateMoves
		  mPosition.SideToMove = -side
		  Var theirMoves() As Integer = mPosition.GenerateMoves
		  mPosition.SideToMove = side
		  
		  Return score * side + 3 * (myMoves.Count - theirMoves.Count)
		End Function
	#tag EndMethod

	#tag Method, Flags = &h21, Description = 4C6F6F6B7320616865616420616E642072657475726E732074686520626573742073636F726520746865207369646520746F206D6F76652063616E20666F7263652E
		Private Function Search(depth As Integer, alpha As Double, beta As Double, ply As Integer, captureDepth As Integer) As Double
		  // This is a "negamax" search with alpha-beta pruning.
		  //   depth         moves still to look ahead, counting both sides
		  //   alpha         a score the side to move is already sure of elsewhere
		  //   beta          a score the opponent won't allow; stop once it is reached
		  //   ply           moves made since the real position, so that quicker wins
		  //                 score higher
		  //   captureDepth  extra captures to follow once depth runs out, so that the
		  //                 search doesn't stop in the middle of a trade
		  
		  // Reading the clock is slow, so only do it every 256 positions.
		  mNodeCount = mNodeCount + 1
		  If mDeadline > 0 And mNodeCount Mod 256 = 0 Then
		    If System.Microseconds > mDeadline Then mStopped = True
		  End If
		  If mStopped Then Return 0
		  
		  // If a king can be taken, the previous move was illegal or was mate.
		  Var moves() As Integer = mPosition.GenerateMoves
		  If mPosition.CanTakeKing(moves) Then Return Engine.kMateScore - ply
		  If moves.Count = 0 Then Return ply - Engine.kMateScore // no move at all is a loss
		  
		  Var best As Double = -kInfinity
		  Var capturesOnly As Boolean = depth <= 0
		  Var nextDepth As Integer = depth - 1
		  Var nextCaptureDepth As Integer = captureDepth
		  If capturesOnly Then
		    // Out of depth: take the score as it stands, or improve it by capturing.
		    best = Evaluate
		    If captureDepth <= 0 Or best >= beta Then Return best
		    If best > alpha Then alpha = best
		    nextDepth = 0
		    nextCaptureDepth = captureDepth - 1
		  End If
		  
		  SortByCapture(moves)
		  For Each packedMove As Integer In moves
		    // Captures come first, so the first quiet move ends a captures-only search.
		    If capturesOnly And mPosition.Board(Engine.MoveTarget(packedMove)) = 0 Then Exit
		  
		    // The opponent's best score, with the sign flipped, is ours.
		    Var undoInfo As Integer = mPosition.MakeMove(packedMove)
		    Var score As Double = -Search(nextDepth, -beta, -alpha, ply + 1, nextCaptureDepth)
		    mPosition.UnmakeMove(packedMove, undoInfo)
		    If mStopped Then Return 0
		  
		    If score > best Then best = score
		    If score > alpha Then alpha = score
		    If alpha >= beta Then Exit // the opponent would never let us get here
		  Next
		  Return best
		End Function
	#tag EndMethod


	#tag Note, Name = About
		Chooses a move. It runs in a thread, so the window stays responsive while it
		thinks. Create one, call Start, and read BestMove once IsDone is True.
		
		A Xojo thread must not touch the user interface, and this one doesn't: it
		works on its own copy of the position, and MainWindow checks IsDone from a
		timer.
		
		The search doesn't use an exception to stop when time runs out, as the
		JavaScript version does, because the debugger would stop at it every time.
		It sets mStopped instead, and each level of the search returns at once.
	#tag EndNote

	#tag Note, Name = Credits
		Monorank: chess with one dimension
		
		Roger Meier, 2026
		Written with Claude (Anthropic)
	#tag EndNote


	#tag Property, Flags = &h0, Description = 5468652063686F73656E206D6F76652C206F7220456E67696E652E6B4E6F4D6F7665206966207468657265206973206E6F6E652E
		BestMove As Integer = -1
	#tag EndProperty

	#tag Property, Flags = &h0, Description = 5468652073636F7265206F6620426573744D6F766520666F7220746865207369646520746F206D6F76652E2041207061776E20697320776F727468203130302E
		BestScore As Double
	#tag EndProperty

	#tag Property, Flags = &h0, Description = 486F77206D616E79206D6F76657320616865616420746865206C61737420636F6D706C65746520736561726368206C6F6F6B65642E
		DepthReached As Integer
	#tag EndProperty

	#tag Property, Flags = &h0, Description = 54727565206F6E636520426573744D6F76652063616E20626520726561642E
		IsDone As Boolean = False
	#tag EndProperty

	#tag Property, Flags = &h0, Description = 5472756520696620746869732073656172636820697320666F72207468652048696E7420627574746F6E2E
		IsHint As Boolean = False
	#tag EndProperty

	#tag Property, Flags = &h21, Description = 5768656E20746F2073746F702C20696E206D6963726F7365636F6E64732C206F72203020666F72206E6F206C696D69742E
		Private mDeadline As Double
	#tag EndProperty

	#tag Property, Flags = &h21
		Private mMaxDepth As Integer
	#tag EndProperty

	#tag Property, Flags = &h21
		Private mNodeCount As Integer
	#tag EndProperty

	#tag Property, Flags = &h21
		Private mNoise As Double
	#tag EndProperty

	#tag Property, Flags = &h21
		Private mPosition As GamePosition
	#tag EndProperty

	#tag Property, Flags = &h21
		Private mSeen As Dictionary
	#tag EndProperty

	#tag Property, Flags = &h21
		Private mStopped As Boolean = False
	#tag EndProperty

	#tag Property, Flags = &h21
		Private mTimeLimit As Double
	#tag EndProperty


	#tag Constant, Name = kCaptureDepth, Type = Double, Dynamic = False, Default = \"4", Scope = Private, Description = 486F77206D616E7920657874726120636170747572657320746F20666F6C6C6F77206F6E63652064657074682072756E73206F75742E
	#tag EndConstant

	#tag Constant, Name = kInfinity, Type = Double, Dynamic = False, Default = \"1000000000", Scope = Private
	#tag EndConstant


	#tag ViewBehavior
		#tag ViewProperty
			Name="Name"
			Visible=true
			Group="ID"
			InitialValue=""
			Type="String"
			EditorType=""
		#tag EndViewProperty
		#tag ViewProperty
			Name="Index"
			Visible=true
			Group="ID"
			InitialValue="-2147483648"
			Type="Integer"
			EditorType=""
		#tag EndViewProperty
		#tag ViewProperty
			Name="Super"
			Visible=true
			Group="ID"
			InitialValue=""
			Type="String"
			EditorType=""
		#tag EndViewProperty
		#tag ViewProperty
			Name="Left"
			Visible=true
			Group="Position"
			InitialValue="0"
			Type="Integer"
			EditorType=""
		#tag EndViewProperty
		#tag ViewProperty
			Name="Top"
			Visible=true
			Group="Position"
			InitialValue="0"
			Type="Integer"
			EditorType=""
		#tag EndViewProperty
	#tag EndViewBehavior
End Class
#tag EndClass
