#tag Class
Protected Class ChessGame
	#tag Method, Flags = &h0, Description = 5374617274732061206E65772067616D652E
		Sub Constructor()
		  Var noMoves() As Integer
		  Replay(noMoves)
		End Sub
	#tag EndMethod

	#tag Method, Flags = &h0, Description = 537461727473206F76657220616E64207265706C6179732061206C697374206F66206D6F7665733A206E6F6E6520666F722061206E65772067616D652C206F7220616C6C2062757420746865206C6173742066657720666F7220556E646F2E
		Sub Replay(moves() As Integer)
		  Position = New GamePosition(kSetup)
		  Seen = New Dictionary
		  Seen.Value(Position.Key) = 1
		  History.RemoveAll
		  Notation.RemoveAll
		  Result = ""
		  ClearSelection
		  For Each packedMove As Integer In moves
		    PlayMove(packedMove)
		  Next
		End Sub
	#tag EndMethod

	#tag Method, Flags = &h0, Description = 54616B6573206261636B2061206D6F76652E20416761696E73742074686520636F6D70757465722C2069747320616E7377657220676F657320746F6F2E
		Sub TakeBack()
		  Var moves() As Integer
		  For Each packedMove As Integer In History
		    moves.Add(packedMove)
		  Next
		  If moves.Count = 0 Then Return
		  
		  // Remove one move, and then go on until it is the player's turn again.
		  moves.RemoveAt(moves.LastIndex)
		  While PlayerSide <> 0 And moves.Count > 0
		    Var side As Integer = Engine.kWhite
		    If moves.Count Mod 2 = 1 Then side = Engine.kBlack
		    If side = PlayerSide Then Exit
		    moves.RemoveAt(moves.LastIndex)
		  Wend
		  Replay(moves)
		End Sub
	#tag EndMethod

	#tag Method, Flags = &h0, Description = 506C6179732061206D6F76652C206E6F74657320697420696E20746865206D6F7665206C69737420616E6420736565732077686574686572207468652067616D65206973206F7665722E
		Sub PlayMove(packedMove As Integer)
		  Var source As Integer = Engine.MoveSource(packedMove)
		  Var target As Integer = Engine.MoveTarget(packedMove)
		  Var kind As Integer = Engine.MoveDrop(packedMove)
		  Var isDrop As Boolean = kind > 0
		  Var isCapture As Boolean = Position.Board(target) <> 0
		  If Not isDrop Then kind = Engine.KindOf(Position.Board(source))
		  
		  Call Position.MakeMove(packedMove)
		  History.Add(packedMove)
		  ClearSelection
		  
		  Var positionKey As String = Position.Key
		  Var timesSeen As Integer = Seen.Lookup(positionKey, 0)
		  timesSeen = timesSeen + 1
		  Seen.Value(positionKey) = timesSeen
		  
		  Var legal() As Integer = Position.LegalMoves
		  Var inCheck As Boolean = Position.IsInCheck(Position.SideToMove)
		  Var winner As String = Engine.SideName(-Position.SideToMove)
		  If legal.Count = 0 And inCheck Then
		    Result = "Checkmate. " + winner + " wins."
		  ElseIf legal.Count = 0 Then
		    Result = "No legal moves left. " + winner + " wins."
		  ElseIf timesSeen >= 3 Then
		    Result = "Same position three times. Draw."
		  End If
		  
		  // Examples: N3-6 moves, B4x10 captures, P@7 is a drop, P13-14=R becomes a
		  // rook. A + at the end means check and # means checkmate.
		  Var entry As String = Engine.PieceLetter(kind)
		  If isDrop Then
		    entry = entry + "@"
		  Else
		    entry = entry + Str(source + 1)
		    If isCapture Then
		      entry = entry + "x"
		    Else
		      entry = entry + "-"
		    End If
		  End If
		  entry = entry + Str(target + 1)
		  If kind = Engine.kPawn And Engine.KindOf(Position.Board(target)) = Engine.kRook Then entry = entry + "=R"
		  If inCheck And legal.Count = 0 Then
		    entry = entry + "#"
		  ElseIf inCheck Then
		    entry = entry + "+"
		  End If
		  Notation.Add(entry)
		End Sub
	#tag EndMethod

	#tag Method, Flags = &h0, Description = 54727565206966206974206973206120706572736F6E2773207475726E2C206E6F742074686520636F6D707574657227732E
		Function IsHumanTurn() As Boolean
		  Return PlayerSide = 0 Or PlayerSide = Position.SideToMove
		End Function
	#tag EndMethod

	#tag Method, Flags = &h0, Description = 54727565206966206120706572736F6E2063616E206D616B652061206D6F7665206E6F772E
		Function CanPlay() As Boolean
		  Return Result = "" And IsHumanTurn
		End Function
	#tag EndMethod

	#tag Method, Flags = &h0, Description = 547275652069662074686520636F6D70757465722073686F756C64206D616B652061206D6F7665206E6F772E
		Function IsComputerTurn() As Boolean
		  Return Result = "" And Not IsHumanTurn
		End Function
	#tag EndMethod

	#tag Method, Flags = &h0, Description = 466F7267657473207468652073656C656374656420706965636520616E64207468652068696E742E
		Sub ClearSelection()
		  mSelectedSquare = -1
		  mSelectedDrop = 0
		  mStuckReason = ""
		  HintMove = Engine.kNoMove
		End Sub
	#tag EndMethod

	#tag Method, Flags = &h0, Description = 53686F77732061206D6F7665207375676765737465642062792074686520636F6D70757465722E
		Sub ShowHint(packedMove As Integer)
		  ClearSelection
		  HintMove = packedMove
		End Sub
	#tag EndMethod

	#tag Method, Flags = &h0, Description = 5468652073717561726520746F20686967686C696768743A207468652073656C6563746564207069656365206F72207468652068696E7427732E206B46726F6D526573657276652069732061207265736572766520706965636520616E64202D31206973206E6F6E652E
		Function ActiveSquare() As Integer
		  If mSelectedSquare >= 0 Then Return mSelectedSquare
		  If HintMove <> Engine.kNoMove Then Return Engine.MoveSource(HintMove)
		  Return -1
		End Function
	#tag EndMethod

	#tag Method, Flags = &h0, Description = 546865206B696E64206F66207265736572766520706965636520746F20686967686C696768742C206F7220302E
		Function ActiveDrop() As Integer
		  If mSelectedSquare >= 0 Then Return mSelectedDrop
		  If HintMove <> Engine.kNoMove Then Return Engine.MoveDrop(HintMove)
		  Return 0
		End Function
	#tag EndMethod

	#tag Method, Flags = &h0, Description = 546865206C6567616C206D6F766573206F662074686520686967686C6967687465642070696563652C206F72206F6E6C792074686520737567676573746564206F6E6520666F7220612068696E742E
		Function ActiveMoves() As Integer()
		  Var found() As Integer
		  If Not CanPlay Or ActiveSquare < 0 Then Return found
		  For Each packedMove As Integer In Position.LegalMoves
		    If Engine.MoveSource(packedMove) = ActiveSquare And Engine.MoveDrop(packedMove) = ActiveDrop Then
		      If mSelectedSquare >= 0 Or packedMove = HintMove Then found.Add(packedMove)
		    End If
		  Next
		  Return found
		End Function
	#tag EndMethod

	#tag Method, Flags = &h0, Description = 48616E646C6573206120636C69636B206F6E2061207371756172652E2052657475726E7320746865206D6F766520746F20706C61792C206F7220456E67696E652E6B4E6F4D6F76652069662074686520636C69636B206F6E6C79206368616E676564207468652073656C656374696F6E2E
		Function ClickSquare(square As Integer) As Integer
		  If Not CanPlay Then Return Engine.kNoMove
		  
		  // Is this a destination of the highlighted piece? Then that is the move.
		  For Each packedMove As Integer In ActiveMoves
		    If Engine.MoveTarget(packedMove) = square Then Return packedMove
		  Next
		  
		  // Otherwise select our own piece here, or clear the selection when it was
		  // already selected or the square isn't ours.
		  Var wasSelected As Boolean = mSelectedSquare = square
		  ClearSelection
		  If Not wasSelected And Position.Board(square) * Position.SideToMove > 0 Then
		    mSelectedSquare = square
		    Var found() As Integer = ActiveMoves
		    If found.Count = 0 Then mStuckReason = WhyStuck(square)
		  End If
		  Return Engine.kNoMove
		End Function
	#tag EndMethod

	#tag Method, Flags = &h0, Description = 48616E646C6573206120636C69636B206F6E20612072657365727665207069656365206F6620746865207369646520746F206D6F76653A2073656C656374732069742C206F7220756E73656C656374732069742E
		Sub ClickReserve(kind As Integer)
		  If Not CanPlay Then Return
		  Var wasSelected As Boolean = mSelectedSquare = Engine.kFromReserve And mSelectedDrop = kind
		  ClearSelection
		  If Not wasSelected Then
		    mSelectedSquare = Engine.kFromReserve
		    mSelectedDrop = kind
		  End If
		End Sub
	#tag EndMethod

	#tag Method, Flags = &h21, Description = 4578706C61696E732077687920746865207069656365206F6E2061207371756172652063616E2774206D6F76652E
		Private Function WhyStuck(square As Integer) As String
		  Var kind As Integer = Engine.KindOf(Position.Board(square))
		  Var pieceText As String = Engine.PieceName(kind).Lowercase
		  
		  Var couldMove As Boolean = False
		  For Each packedMove As Integer In Position.GenerateMoves
		    If Engine.MoveSource(packedMove) = square Then couldMove = True
		  Next
		  
		  If Not couldMove Then Return "That " + pieceText + " is blocked by your own pieces."
		  If kind = Engine.kKing Then Return "Your king has no safe square to move to."
		  If Position.IsInCheck(Position.SideToMove) Then
		    Return "Moving that " + pieceText + " wouldn't get your king out of check."
		  End If
		  Return "That " + pieceText + " is pinned: moving it would leave your king in check."
		End Function
	#tag EndMethod

	#tag Method, Flags = &h0, Description = 546865206D65737361676520746F2073686F772061626F76652074686520626F6172642E
		Function StatusText() As String
		  If Result <> "" Then Return Result
		  If mStuckReason <> "" Then Return mStuckReason
		  
		  Var side As String = Engine.SideName(Position.SideToMove)
		  Var inCheck As Boolean = Position.IsInCheck(Position.SideToMove)
		  If Not IsHumanTurn Then
		    If inCheck Then Return side + " is thinking, in check..."
		    Return side + " is thinking..."
		  End If
		  If inCheck Then Return side + " to move: you are in check."
		  If History.Count = 0 Then Return side + " to move. Choose a piece to see where it can go."
		  Return side + " to move."
		End Function
	#tag EndMethod

	#tag Method, Flags = &h0, Description = 546865206D6F7665206C69737420617320746578742C207375636820617320312E2050352D36204231312D392E205374617274732061742074686520676976656E20656E7472792C207768696368206D757374206265206F6E65206F6620576869746527732E
		Function MoveListText(firstEntry As Integer) As String
		  Var entries() As String
		  For i As Integer = firstEntry To Notation.LastIndex
		    If i Mod 2 = 0 Then
		      entries.Add(Str(i \ 2 + 1) + ". " + Notation(i))
		    Else
		      entries.Add(Notation(i))
		    End If
		  Next
		  Var moveList As String = String.FromArray(entries, "  ")
		  If firstEntry > 0 Then moveList = "...  " + moveList
		  Return moveList
		End Function
	#tag EndMethod


	#tag Note, Name = About
		A game in progress: the position, the moves so far, and which piece the
		player has selected. It draws nothing. MainWindow tells it what was clicked,
		and GameCanvas shows its state.
	#tag EndNote

	#tag Note, Name = Credits
		Monorank: chess with one dimension
		
		Roger Meier, 2026
		Written with Claude (Anthropic)
	#tag EndNote


	#tag Property, Flags = &h0, Description = 546865206D6F766520737567676573746564206279207468652048696E7420627574746F6E2C206F7220456E67696E652E6B4E6F4D6F76652E
		HintMove As Integer = -1
	#tag EndProperty

	#tag Property, Flags = &h0, Description = 4576657279206D6F766520706C617965642C20776869636820697320616C6C207468617420556E646F206E656564732E
		History() As Integer
	#tag EndProperty

	#tag Property, Flags = &h0, Description = 5468652073616D65206D6F76657320617320746578742C20666F7220746865206D6F7665206C6973742E
		Notation() As String
	#tag EndProperty

	#tag Property, Flags = &h0, Description = 312069662074686520706C617965722069732057686974652C202D3120666F7220426C61636B2C203020666F722074776F20706C61796572732E
		PlayerSide As Integer = 1
	#tag EndProperty

	#tag Property, Flags = &h0, Description = 5468652063757272656E7420706F736974696F6E2E
		Position As GamePosition
	#tag EndProperty

	#tag Property, Flags = &h0, Description = 546865206D657373616765206F6E6365207468652067616D65206973206F7665722C206F746865727769736520656D7074792E
		Result As String
	#tag EndProperty

	#tag Property, Flags = &h0, Description = 486F77206F6674656E206561636820706F736974696F6E20686173206F636375727265642C2062792047616D65506F736974696F6E2E4B65792E
		Seen As Dictionary
	#tag EndProperty

	#tag Property, Flags = &h21, Description = 546865206B696E64206F6620726573657276652070696563652073656C65637465642C206F7220302E
		Private mSelectedDrop As Integer = 0
	#tag EndProperty

	#tag Property, Flags = &h21, Description = 5468652073656C6563746564207371756172652C206B46726F6D5265736572766520666F72206120726573657276652070696563652C206F72202D3120666F72206E6F6E652E
		Private mSelectedSquare As Integer = -1
	#tag EndProperty

	#tag Property, Flags = &h21, Description = 57687920746865207069656365206A75737420636C69636B65642063616E2774206D6F76652E
		Private mStuckReason As String
	#tag EndProperty


	#tag Constant, Name = kSetup, Type = String, Dynamic = False, Default = \"KRNBP....pbnrk", Scope = Public, Description = 546865207374617274696E6720706F736974696F6E2E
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
