#tag Class
Protected Class GamePosition
	#tag Method, Flags = &h0, Description = 53657473207570206120706F736974696F6E2066726F6D20746578742073756368206173204B524E42502E2E2E2E70626E726B2E
		Sub Constructor(setup As String)
		  For i As Integer = 0 To setup.Length - 1
		    Board(i) = Engine.PieceFromLetter(setup.Middle(i, 1))
		  Next
		  SideToMove = Engine.kWhite
		End Sub
	#tag EndMethod

	#tag Method, Flags = &h0, Description = 52657475726E7320616E20696E646570656E64656E7420636F7079206F66207468697320706F736974696F6E2E
		Function Clone() As GamePosition
		  Var copy As New GamePosition("")
		  For i As Integer = 0 To Engine.kLastSquare
		    copy.Board(i) = Board(i)
		  Next
		  For kind As Integer = Engine.kPawn To Engine.kRook
		    copy.Reserve(0, kind) = Reserve(0, kind)
		    copy.Reserve(1, kind) = Reserve(1, kind)
		  Next
		  copy.SideToMove = SideToMove
		  Return copy
		End Function
	#tag EndMethod

	#tag Method, Flags = &h0, Description = 412074657874206B65792074686174206973207468652073616D65207768656E65766572207468652073616D6520706F736974696F6E20636F6D657320757020616761696E2E
		Function Key() As String
		  Var parts() As String
		  For i As Integer = 0 To Engine.kLastSquare
		    parts.Add(Board(i).ToString)
		  Next
		  For kind As Integer = Engine.kPawn To Engine.kRook
		    parts.Add(Reserve(0, kind).ToString)
		    parts.Add(Reserve(1, kind).ToString)
		  Next
		  parts.Add(SideToMove.ToString)
		  Return String.FromArray(parts, ",")
		End Function
	#tag EndMethod

	#tag Method, Flags = &h0, Description = 5468652066617220656E642073717561726520666F72206120736964652C20776865726520697473207061776E73206265636F6D6520726F6F6B732E
		Function FarSquare(side As Integer) As Integer
		  If side > 0 Then Return Engine.kLastSquare
		  Return 0
		End Function
	#tag EndMethod

	#tag Method, Flags = &h21, Description = 416464732061206D6F7665206966206974207374617973206F6E2074686520626F61726420616E6420646F65736E2774206C616E64206F6E2074686520706C617965722773206F776E2070696563652E
		Private Sub AddStep(moves() As Integer, source As Integer, target As Integer)
		  If target < 0 Or target > Engine.kLastSquare Then Return
		  If Board(target) * SideToMove > 0 Then Return
		  moves.Add(Engine.PackMove(source, target, 0))
		End Sub
	#tag EndMethod

	#tag Method, Flags = &h21, Description = 4164647320746865206D6F766573206F66206120726F6F6B206F7220626973686F7020736C6964696E6720696E206F6E6520646972656374696F6E2E
		Private Sub AddSlide(moves() As Integer, source As Integer, stride As Integer)
		  // Slide until something blocks the way, whichever side it belongs to.
		  Var target As Integer = source + stride
		  While target >= 0 And target <= Engine.kLastSquare
		    AddStep(moves, source, target)
		    If Board(target) <> 0 Then Exit
		    target = target + stride
		  Wend
		End Sub
	#tag EndMethod

	#tag Method, Flags = &h0, Description = 4C69737473206576657279206D6F766520746865207069656365732063616E206D616B652C20776974686F757420636865636B696E672077686574686572206974206C65617665732074686520706C617965722773206F776E206B696E6720696E20636865636B2E
		Function GenerateMoves() As Integer()
		  // LegalMoves does the check for check. The search uses this faster list
		  // and simply notices when a king is taken.
		  #Pragma DisableBackgroundTasks
		  
		  Var moves() As Integer
		  
		  For source As Integer = 0 To Engine.kLastSquare
		    Select Case Board(source) * SideToMove
		    Case Engine.kPawn
		      // One step forward, capturing the same way.
		      AddStep(moves, source, source + SideToMove)
		  
		    Case Engine.kKnight
		      // Leaps exactly 2 or 3 squares, over anything.
		      AddStep(moves, source, source - 2)
		      AddStep(moves, source, source + 2)
		      AddStep(moves, source, source - 3)
		      AddStep(moves, source, source + 3)
		  
		    Case Engine.kBishop
		      // Two squares at a time, which keeps it on its own color and lets
		      // it pass over whatever stands on the other color.
		      AddSlide(moves, source, -2)
		      AddSlide(moves, source, 2)
		  
		    Case Engine.kRook
		      AddSlide(moves, source, -1)
		      AddSlide(moves, source, 1)
		  
		    Case Engine.kKing
		      AddStep(moves, source, source - 1)
		      AddStep(moves, source, source + 1)
		    End Select
		  Next
		  
		  // Drops: any reserve piece on any empty square, except that a pawn can't
		  // go on the far end square, where it would have no move left.
		  Var owner As Integer = Engine.ReserveIndex(SideToMove)
		  For kind As Integer = Engine.kPawn To Engine.kRook
		    If Reserve(owner, kind) > 0 Then
		      For target As Integer = 0 To Engine.kLastSquare
		        If Board(target) = 0 And (kind <> Engine.kPawn Or target <> FarSquare(SideToMove)) Then
		          moves.Add(Engine.PackMove(Engine.kFromReserve, target, kind))
		        End If
		      Next
		    End If
		  Next
		  
		  Return moves
		End Function
	#tag EndMethod

	#tag Method, Flags = &h0, Description = 506C6179732061206D6F7665206279206368616E67696E67207468697320706F736974696F6E2E2052657475726E73207768617420556E6D616B654D6F7665206E6565647320746F2074616B65206974206261636B2E
		Function MakeMove(packedMove As Integer) As Integer
		  Var source As Integer = Engine.MoveSource(packedMove)
		  Var target As Integer = Engine.MoveTarget(packedMove)
		  Var dropKind As Integer = Engine.MoveDrop(packedMove)
		  Var owner As Integer = Engine.ReserveIndex(SideToMove)
		  Var moved As Integer
		  Var captured As Integer
		  
		  If dropKind > 0 Then
		    Board(target) = dropKind * SideToMove
		    Reserve(owner, dropKind) = Reserve(owner, dropKind) - 1
		  Else
		    moved = Board(source)
		    captured = Board(target)
		  
		    // A captured piece changes sides. Kings are only ever captured inside
		    // the search, and never go into the reserve.
		    Var kind As Integer = Engine.KindOf(captured)
		    If kind > 0 And kind < Engine.kKing Then
		      Reserve(owner, kind) = Reserve(owner, kind) + 1
		    End If
		  
		    Board(source) = 0
		    Board(target) = moved
		  
		    // A pawn reaching the far end becomes a rook.
		    If moved * SideToMove = Engine.kPawn And target = FarSquare(SideToMove) Then
		      Board(target) = Engine.kRook * SideToMove
		    End If
		  End If
		  
		  SideToMove = -SideToMove
		  
		  // Pack both pieces into one integer. Adding 8 makes them positive.
		  Return (moved + 8) + 16 * (captured + 8)
		End Function
	#tag EndMethod

	#tag Method, Flags = &h0, Description = 54616B6573206261636B2061206D6F76652C20676976656E2077686174204D616B654D6F76652072657475726E656420666F722069742E
		Sub UnmakeMove(packedMove As Integer, undoInfo As Integer)
		  Var source As Integer = Engine.MoveSource(packedMove)
		  Var target As Integer = Engine.MoveTarget(packedMove)
		  Var dropKind As Integer = Engine.MoveDrop(packedMove)
		  
		  SideToMove = -SideToMove
		  Var owner As Integer = Engine.ReserveIndex(SideToMove)
		  
		  If dropKind > 0 Then
		    Board(target) = 0
		    Reserve(owner, dropKind) = Reserve(owner, dropKind) + 1
		  Else
		    Var moved As Integer = (undoInfo Mod 16) - 8
		    Var captured As Integer = (undoInfo \ 16) - 8
		    Var kind As Integer = Engine.KindOf(captured)
		    If kind > 0 And kind < Engine.kKing Then
		      Reserve(owner, kind) = Reserve(owner, kind) - 1
		    End If
		    Board(source) = moved
		    Board(target) = captured
		  End If
		End Sub
	#tag EndMethod

	#tag Method, Flags = &h0, Description = 5472756520696620616E79206D6F766520696E20746865206C6973742063617074757265732061206B696E672E
		Function CanTakeKing(moves() As Integer) As Boolean
		  For Each packedMove As Integer In moves
		    If Engine.KindOf(Board(Engine.MoveTarget(packedMove))) = Engine.kKing Then Return True
		  Next
		  Return False
		End Function
	#tag EndMethod

	#tag Method, Flags = &h0, Description = 54727565206966207468697320736964652773206B696E6720697320756E6465722061747461636B2E
		Function IsInCheck(side As Integer) As Boolean
		  // Ask whether the opponent could take the king if it were their move.
		  Var savedSide As Integer = SideToMove
		  SideToMove = -side
		  Var attacked As Boolean = CanTakeKing(GenerateMoves)
		  SideToMove = savedSide
		  Return attacked
		End Function
	#tag EndMethod

	#tag Method, Flags = &h0, Description = 546865206D6F766573206120706C61796572206D6179207265616C6C79206D616B652E20416E20656D707479206C697374206D65616E7320746865207369646520746F206D6F766520686173206C6F73742E
		Function LegalMoves() As Integer()
		  Var legal() As Integer
		  Var side As Integer = SideToMove
		  For Each packedMove As Integer In GenerateMoves
		    Var undoInfo As Integer = MakeMove(packedMove)
		    If Not IsInCheck(side) Then legal.Add(packedMove)
		    UnmakeMove(packedMove, undoInfo)
		  Next
		  Return legal
		End Function
	#tag EndMethod

	#tag Method, Flags = &h0, Description = 5472756520666F72206561636820737175617265206120736964652061747461636B732077697468207468652070696563657320616C7265616479206F6E2074686520626F6172642E2044726F707320617265206E6F7420636F756E7465642E
		Function AttackedSquares(side As Integer) As Boolean()
		  // Unlike GenerateMoves, this includes squares that hold the side's own
		  // pieces, because those pieces are protected.
		  Var attacked() As Boolean
		  attacked.ResizeTo(Engine.kLastSquare)
		  Var strides() As Integer
		  
		  For source As Integer = 0 To Engine.kLastSquare
		    strides.RemoveAll
		    Var slides As Boolean = False
		  
		    Select Case Board(source) * side
		    Case Engine.kPawn
		      strides.Add(side)
		    Case Engine.kKnight
		      strides.Add(-3)
		      strides.Add(-2)
		      strides.Add(2)
		      strides.Add(3)
		    Case Engine.kBishop
		      strides.Add(-2)
		      strides.Add(2)
		      slides = True
		    Case Engine.kRook
		      strides.Add(-1)
		      strides.Add(1)
		      slides = True
		    Case Engine.kKing
		      strides.Add(-1)
		      strides.Add(1)
		    End Select
		  
		    For Each stride As Integer In strides
		      Var target As Integer = source + stride
		      While target >= 0 And target <= Engine.kLastSquare
		        attacked(target) = True
		        If Board(target) <> 0 Or Not slides Then Exit
		        target = target + stride
		      Wend
		    Next
		  Next
		  
		  Return attacked
		End Function
	#tag EndMethod


	#tag Note, Name = About
		One position in the game, and the rules for changing it. This class knows
		nothing about the screen or about how to play well.
	#tag EndNote

	#tag Note, Name = Credits
		Monorank: chess with one dimension
		
		Roger Meier, 2026
		Written with Claude (Anthropic)
	#tag EndNote


	#tag Property, Flags = &h0, Description = 54686520313420737175617265732E205365652074686520456E67696E65206D6F64756C6520666F7220746865207069656365206E756D626572732E
		Board(13) As Integer
	#tag EndProperty

	#tag Property, Flags = &h0, Description = 4361707475726564207069656365732077616974696E6720746F2062652064726F707065643A2052657365727665287369646520696E6465782C206B696E6429206973206120636F756E742E
		Reserve(1, 4) As Integer
	#tag EndProperty

	#tag Property, Flags = &h0, Description = 3120666F722057686974652C202D3120666F7220426C61636B2E
		SideToMove As Integer = 1
	#tag EndProperty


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
