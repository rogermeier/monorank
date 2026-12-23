#tag Module
Protected Module Engine
	#tag Method, Flags = &h1, Description = 5061636B732061206D6F766520696E746F206F6E6520696E74656765722E
		Protected Function PackMove(source As Integer, target As Integer, dropKind As Integer) As Integer
		  Return source + 16 * target + 256 * dropKind
		End Function
	#tag EndMethod

	#tag Method, Flags = &h1, Description = 546865207371756172652061206D6F7665207374617274732066726F6D2C206F72206B46726F6D5265736572766520666F7220612064726F702E
		Protected Function MoveSource(packedMove As Integer) As Integer
		  Return packedMove Mod 16
		End Function
	#tag EndMethod

	#tag Method, Flags = &h1, Description = 546865207371756172652061206D6F766520656E6473206F6E2E
		Protected Function MoveTarget(packedMove As Integer) As Integer
		  Return (packedMove \ 16) Mod 16
		End Function
	#tag EndMethod

	#tag Method, Flags = &h1, Description = 546865206B696E64206F662070696563652061206D6F76652064726F70732C206F72203020666F722061206E6F726D616C206D6F76652E
		Protected Function MoveDrop(packedMove As Integer) As Integer
		  Return packedMove \ 256
		End Function
	#tag EndMethod

	#tag Method, Flags = &h1, Description = 546865206B696E64206F6620612070696563652C203120746F20352C2077686963686576657220736964652069742062656C6F6E677320746F2E
		Protected Function KindOf(piece As Integer) As Integer
		  If piece < 0 Then Return -piece
		  Return piece
		End Function
	#tag EndMethod

	#tag Method, Flags = &h1, Description = 54686520696E646578206F662061207369646520696E2047616D65506F736974696F6E2E526573657276653A203020666F722057686974652C203120666F7220426C61636B2E
		Protected Function ReserveIndex(side As Integer) As Integer
		  If side > 0 Then Return 0
		  Return 1
		End Function
	#tag EndMethod

	#tag Method, Flags = &h1, Description = 576861742061206B696E64206F6620706965636520697320776F72746820746F2074686520636F6D70757465722E
		Protected Function PieceValue(kind As Integer) As Integer
		  // The king has no value here because losing it is handled separately.
		  Select Case kind
		  Case kPawn
		    Return 100
		  Case kKnight, kBishop
		    Return 300
		  Case kRook
		    Return 500
		  End Select
		  Return 0
		End Function
	#tag EndMethod

	#tag Method, Flags = &h1, Description = 546865206E616D65206F662061206B696E64206F662070696563652E
		Protected Function PieceName(kind As Integer) As String
		  Select Case kind
		  Case kPawn
		    Return "Pawn"
		  Case kKnight
		    Return "Knight"
		  Case kBishop
		    Return "Bishop"
		  Case kRook
		    Return "Rook"
		  Case kKing
		    Return "King"
		  End Select
		  Return ""
		End Function
	#tag EndMethod

	#tag Method, Flags = &h1, Description = 546865206C657474657220666F722061206B696E64206F6620706965636520696E20746865206D6F7665206C6973742E
		Protected Function PieceLetter(kind As Integer) As String
		  If kind = kKnight Then Return "N"
		  Return PieceName(kind).Left(1)
		End Function
	#tag EndMethod

	#tag Method, Flags = &h1, Description = 546865206E616D65206F66206120736964652E
		Protected Function SideName(side As Integer) As String
		  If side > 0 Then Return "White"
		  Return "Black"
		End Function
	#tag EndMethod

	#tag Method, Flags = &h1, Description = 5475726E732061206C65747465722073756368206173204B206F72206E20696E746F20612070696563652E204361706974616C73206172652057686974652C20736D616C6C206C6574746572732061726520426C61636B2C20616E6420616E797468696E6720656C736520697320616E20656D707479207371756172652E
		Protected Function PieceFromLetter(letter As String) As Integer
		  // IndexOf ignores case, so the character code tells the sides apart.
		  Var letters As String = "PNBRK"
		  Var kind As Integer = letters.IndexOf(letter) + 1
		  If kind > 0 And letter.Asc >= 97 Then Return -kind
		  Return kind
		End Function
	#tag EndMethod


	#tag Note, Name = About
		The basic vocabulary of the game, shared by every other class.
		
		PIECES are small integers. White is positive and Black is negative:
		    1 pawn   2 knight   3 bishop   4 rook   5 king   0 empty square
		
		SIDES are 1 for White and -1 for Black. White moves up the board and Black
		moves down, so a side is also the direction in which its pawns move, and
		piece * side is positive when the piece belongs to that side.
		
		SQUARES are numbered 0 to 13 in the code and shown as 1 to 14 on screen.
		
		MOVES are packed into one integer, which keeps the search fast because it
		doesn't have to create objects:
		    source + 16 * target + 256 * drop
		For a normal move, drop is 0. For a drop from the reserve, source is
		kFromReserve (15) and drop is the kind of piece.
	#tag EndNote

	#tag Note, Name = Credits
		Monorank: chess with one dimension
		
		Roger Meier, 2026
		Written with Claude (Anthropic)
	#tag EndNote


	#tag Constant, Name = kPawn, Type = Double, Dynamic = False, Default = \"1", Scope = Protected
	#tag EndConstant

	#tag Constant, Name = kKnight, Type = Double, Dynamic = False, Default = \"2", Scope = Protected
	#tag EndConstant

	#tag Constant, Name = kBishop, Type = Double, Dynamic = False, Default = \"3", Scope = Protected
	#tag EndConstant

	#tag Constant, Name = kRook, Type = Double, Dynamic = False, Default = \"4", Scope = Protected
	#tag EndConstant

	#tag Constant, Name = kKing, Type = Double, Dynamic = False, Default = \"5", Scope = Protected
	#tag EndConstant

	#tag Constant, Name = kWhite, Type = Double, Dynamic = False, Default = \"1", Scope = Protected
	#tag EndConstant

	#tag Constant, Name = kBlack, Type = Double, Dynamic = False, Default = \"-1", Scope = Protected
	#tag EndConstant

	#tag Constant, Name = kLastSquare, Type = Double, Dynamic = False, Default = \"13", Scope = Protected, Description = 54686520686967686573742073717561726520696E6465782E
	#tag EndConstant

	#tag Constant, Name = kFromReserve, Type = Double, Dynamic = False, Default = \"15", Scope = Protected, Description = 54686520736F7572636520737175617265206F662061206D6F766520746861742064726F7073206120726573657276652070696563652E
	#tag EndConstant

	#tag Constant, Name = kNoMove, Type = Double, Dynamic = False, Default = \"-1", Scope = Protected
	#tag EndConstant

	#tag Constant, Name = kMateScore, Type = Double, Dynamic = False, Default = \"1000000", Scope = Protected, Description = 5468652073636F726520666F722077696E6E696E672E20466172206C6172676572207468616E20616E79206D6174657269616C2073636F72652E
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
End Module
#tag EndModule
