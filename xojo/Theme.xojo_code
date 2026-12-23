#tag Module
Protected Module Theme
	#tag Method, Flags = &h1, Description = 546865206261636B67726F756E64206F66207468652067616D652E
		Protected Function Ground() As Color
		  If Color.IsDarkMode Then Return &c3A1030
		  Return &cF7BD2B
		End Function
	#tag EndMethod

	#tag Method, Flags = &h1, Description = 546865206261636B67726F756E64206F66207468652068656C702077696E646F77732E
		Protected Function Paper() As Color
		  If Color.IsDarkMode Then Return &c280A21
		  Return &cFFF6DF
		End Function
	#tag EndMethod

	#tag Method, Flags = &h1, Description = 54686520636F6C6F72206F662074657874206F6E2047726F756E6420616E642050617065722E
		Protected Function Ink() As Color
		  If Color.IsDarkMode Then Return &cFFF0D2
		  Return &c1D1408
		End Function
	#tag EndMethod

	#tag Method, Flags = &h1, Description = 4E65617220626C61636B2C20666F722074686520626F6172642773206564676520616E6420426C61636B2773207069656365732E
		Protected Function Dark() As Color
		  Return &c1D1408
		End Function
	#tag EndMethod

	#tag Method, Flags = &h1, Description = 546865206C69676874206F72206461726B2073717561726520636F6C6F7220666F7220612073717561726520696E6465782E
		Protected Function SquareColor(square As Integer) As Color
		  If square Mod 2 = 1 Then Return &c8D6A4A
		  Return &cFFFAF0
		End Function
	#tag EndMethod

	#tag Method, Flags = &h1, Description = 54686520626C7565206F66207468652073656C656374656420706965636520616E64206974732064657374696E6174696F6E732E
		Protected Function Accent() As Color
		  Return &c1746C9
		End Function
	#tag EndMethod

	#tag Method, Flags = &h1, Description = 5468652079656C6C6F77206672616D652061726F756E6420746865206C617374206D6F76652E
		Protected Function LastMove() As Color
		  Return &cF7BD2B
		End Function
	#tag EndMethod

	#tag Method, Flags = &h1, Description = 54686520726564206F662061747461636B6564207371756172657320616E642061206B696E6720696E20636865636B2E
		Protected Function Danger() As Color
		  Return &cE5202A
		End Function
	#tag EndMethod

	#tag Method, Flags = &h1, Description = 54686520636F6C6F72206F662061207265736572766520627574746F6E2E
		Protected Function ReserveButton() As Color
		  Return &cC9A67C
		End Function
	#tag EndMethod

	#tag Method, Flags = &h1, Description = 44726177732061206672616D65206A75737420696E7369646520612072656374616E676C652E
		Protected Sub DrawFrame(g As Graphics, x As Double, y As Double, width As Double, height As Double, thickness As Double)
		  g.FillRectangle(x, y, width, thickness)
		  g.FillRectangle(x, y + height - thickness, width, thickness)
		  g.FillRectangle(x, y, thickness, height)
		  g.FillRectangle(x + width - thickness, y, thickness, height)
		End Sub
	#tag EndMethod

	#tag Method, Flags = &h1, Description = 4472617773206120626C756520646F742077697468206120776869746520656467652C2063656E7465726564206F6E206120706F696E742E
		Protected Sub DrawDot(g As Graphics, centerX As Double, centerY As Double, diameter As Double)
		  g.DrawingColor = &cFFFFFF
		  g.FillOval(centerX - diameter / 2, centerY - diameter / 2, diameter, diameter)
		  g.DrawingColor = Accent
		  g.FillOval(centerX - diameter / 2 + 2, centerY - diameter / 2 + 2, diameter - 4, diameter - 4)
		End Sub
	#tag EndMethod

	#tag Method, Flags = &h1, Description = 4472617773206120706965636520696E20612073717561726520626F782E20506F736974697665207069656365732061726520576869746520616E64206E65676174697665206F6E657320426C61636B2E
		Protected Sub DrawPiece(g As Graphics, piece As Integer, x As Double, y As Double, size As Double)
		  Var shape As String
		  Select Case Engine.KindOf(piece)
		  Case Engine.kPawn
		    shape = kPawnShape
		  Case Engine.kKnight
		    shape = kKnightShape
		  Case Engine.kBishop
		    shape = kBishopShape
		  Case Engine.kRook
		    shape = kRookShape
		  Case Engine.kKing
		    shape = kKingShape
		  Else
		    Return
		  End Select
		  
		  Var fillColor As Color = &cFFFDF6
		  Var lineColor As Color = &c1D1408
		  Var lineWidth As Double = 2
		  If piece < 0 Then
		    fillColor = &c1D1408
		    lineColor = &cFFFDF6
		    lineWidth = 1.3
		  End If
		  
		  Var zoom As Double = size / 40
		  Var figure As GraphicsPath = ShapePath(shape, x, y, zoom)
		  Var foot As GraphicsPath = ShapePath(kBaseShape, x, y, zoom)
		  
		  g.PenSize = lineWidth * zoom
		  g.LineJoin = Graphics.LineJoinTypes.Round
		  g.DrawingColor = fillColor
		  g.FillPath(figure, True)
		  g.FillPath(foot, True)
		  g.DrawingColor = lineColor
		  g.DrawPath(figure, True)
		  g.DrawPath(foot, True)
		  g.PenSize = 1
		End Sub
	#tag EndMethod

	#tag Method, Flags = &h21, Description = 5475726E73206F6E65206F662074686520736861706520636F6E7374616E747320696E746F206120706174682C206D6F76656420746F20782C207920616E6420656E6C6172676564206279207A6F6F6D2E
		Private Function ShapePath(shape As String, x As Double, y As Double, zoom As Double) As GraphicsPath
		  Var path As New GraphicsPath
		  Var parts() As String = shape.Split(" ")
		  Var values() As Double
		  Var i As Integer = 0
		  
		  While i <= parts.LastIndex
		    // How many numbers follow the letter: 6 for a curve and 2 otherwise.
		    Var command As String = parts(i)
		    Var valueCount As Integer = 2
		    If command = "C" Then valueCount = 6
		  
		    // The numbers alternate between x and y. ToDouble always expects a
		    // decimal point, whatever the system's language is.
		    values.RemoveAll
		    For n As Integer = 1 To valueCount
		      If n Mod 2 = 1 Then
		        values.Add(x + parts(i + n).ToDouble * zoom)
		      Else
		        values.Add(y + parts(i + n).ToDouble * zoom)
		      End If
		    Next
		  
		    Select Case command
		    Case "M"
		      path.MoveToPoint(values(0), values(1))
		    Case "L"
		      path.AddLineToPoint(values(0), values(1))
		    Case "C"
		      path.AddCurveToPoint(values(0), values(1), values(2), values(3), values(4), values(5))
		    End Select
		    i = i + valueCount + 1
		  Wend
		  
		  Return path
		End Function
	#tag EndMethod


	#tag Note, Name = About
		The colors, and the drawing shared by the board, the reserves and the help
		diagrams. Change the look of the game here.
		
		The piece outlines are drawn in a 40 x 40 box. They are written like SVG
		paths, using only M (move), L (line) and C (curve) with absolute positions.
	#tag EndNote

	#tag Note, Name = Credits
		Monorank: chess with one dimension
		
		Roger Meier, 2026
		Written with Claude (Anthropic)
	#tag EndNote


	#tag Constant, Name = kPawnShape, Type = String, Dynamic = False, Default = \"M 20 7 C 21.22 6.99 22.42 7.36 23.42 8.05 C 24.43 8.74 25.2 9.72 25.64 10.86 C 26.07 12.01 26.15 13.25 25.86 14.44 C 25.56 15.62 24.92 16.69 24 17.5 L 26 28 L 14 28 L 16 17.5 C 15.08 16.69 14.44 15.62 14.14 14.44 C 13.85 13.25 13.93 12.01 14.36 10.86 C 14.8 9.72 15.57 8.74 16.58 8.05 C 17.58 7.36 18.78 6.99 20 7", Scope = Private
	#tag EndConstant

	#tag Constant, Name = kKnightShape, Type = String, Dynamic = False, Default = \"M 13 28 C 13 21 19 20 19 16 C 16 18 14 20 11 19 L 10 15 C 14 12 15 7 20 6 L 21 3 L 24 7 C 30 11 30 19 29 28", Scope = Private
	#tag EndConstant

	#tag Constant, Name = kBishopShape, Type = String, Dynamic = False, Default = \"M 20 3 C 20.56 3.04 21.1 3.24 21.55 3.57 C 22 3.9 22.35 4.36 22.56 4.88 C 22.77 5.4 22.82 5.97 22.73 6.52 C 22.63 7.07 22.38 7.58 22 8 C 27 12 29 17 26 21 L 25 28 L 15 28 L 14 21 C 11 17 13 12 18 8 C 17.62 7.58 17.37 7.07 17.27 6.52 C 17.18 5.97 17.23 5.4 17.44 4.88 C 17.65 4.36 18 3.9 18.45 3.57 C 18.9 3.24 19.44 3.04 20 3", Scope = Private
	#tag EndConstant

	#tag Constant, Name = kRookShape, Type = String, Dynamic = False, Default = \"M 11 6 L 15 6 L 15 9 L 18 9 L 18 6 L 22 6 L 22 9 L 25 9 L 25 6 L 29 6 L 29 14 L 26 16 L 26 28 L 14 28 L 14 16 L 11 14", Scope = Private
	#tag EndConstant

	#tag Constant, Name = kKingShape, Type = String, Dynamic = False, Default = \"M 18.5 2 L 21.5 2 L 21.5 5 L 24.5 5 L 24.5 8 L 21.5 8 L 21.5 11 C 30.5 8 34.5 15 27.5 22 L 26.5 28 L 13.5 28 L 12.5 22 C 5.5 15 9.5 8 18.5 11 L 18.5 8 L 15.5 8 L 15.5 5 L 18.5 5", Scope = Private
	#tag EndConstant

	#tag Constant, Name = kBaseShape, Type = String, Dynamic = False, Default = \"M 10 29 L 30 29 L 32 36 L 8 36", Scope = Private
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
