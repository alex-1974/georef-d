import georef;
import fixtures;
import std.stdio : writeln;
import std.math : abs, isNaN;

struct A { enum id="review-a"; enum dimension=2; }
struct B { enum id="review-b"; enum dimension=2; }
struct C { enum id="review-c"; enum dimension=2; }
alias CA = Coordinate!(A,double);
alias CB = Coordinate!(B,double);
alias CC = Coordinate!(C,double);
alias AB = AffineTransform!(A,B,double,2);
alias BC = AffineTransform!(B,C,double,2);

double maxScaledError = 0;
void close(double actual, double expected) {
    auto scale=abs(expected)>1 ? abs(expected) : 1;
    auto error=abs(actual-expected)/scale;
    if (error>maxScaledError) maxScaledError=error;
    if (isNaN(actual) || error>1e-12) {
        writeln("numeric mismatch actual=",actual," expected=",expected," scaled error=",error);
        assert(false,"inverse oracle mismatch");
    }
}

T[2] components(T)(double[2] v) { return [cast(T)v[0],cast(T)v[1]]; }
T[2][2] matrixComponents(T)(double[2][2] m) { return [components!T(m[0]),components!T(m[1])]; }
version(Affine) {
void affineCases(T)() {
    foreach(c; cases) {
        auto first=AffineTransform!(A,B,T,2)(matrixComponents!T(c.a),components!T(c.u));
        auto second=AffineTransform!(B,C,T,2)(matrixComponents!T(c.b),components!T(c.v));
        auto combined=composeAffine(first,second);
        foreach(r;0..2) {
            assert(combined.matrix[r] == components!T(c.product[r]),"composed matrix oracle");
            assert(combined.offset[r] == cast(T)c.off[r],"composed offset oracle");
        }
        auto p=Coordinate!(A,T)(components!T(c.p));
        assert(first.forward(p).values == components!T(c.ap));
        assert(combined.forward(p).values == components!T(c.bp),"composed forward oracle");
        assert(compose(first,second).forward(p).values == components!T(c.bp));
        // Both identities and an all-zero second matrix challenge every cell.
        auto leftId=AffineTransform!(A,A,T,2)([[1,0],[0,1]],[0,0]);
        auto rightId=AffineTransform!(B,B,T,2)([[1,0],[0,1]],[0,0]);
        assert(composeAffine(leftId,first).matrix==first.matrix);
        assert(composeAffine(first,rightId).offset==first.offset);
        auto zero=AffineTransform!(B,C,T,2)([[0,0],[0,0]],[3,-7]);
        assert(composeAffine(first,zero).matrix==matrixComponents!T([[0,0],[0,0]]));
        assert(composeAffine(first,zero).forward(p).values==components!T([3,-7]));
    }
}
}

version(Ctfe) {
enum first=AB([[2,-1],[3,4]],[5,-2]);
enum second=BC([[0,2],[-1,3]],[-7,6]);
enum combined=composeAffine(first,second);
static assert(combined.matrix==[[6,8],[7,13]]);
static assert(combined.offset==[-11,-5]);
static assert(combined.forward(CA([4,-3])).values==[-11,-16]);
}

version(Dynamic) {
void assertInit(ref DynamicAffineTransform value) {
    assert(value.sourceId.length==0 && value.targetId.length==0);
    assert(value.dimension==0 && value.matrix.length==0 && value.offset.length==0);
    assert(value.cost==1.0 && isNaN(value.uncertainty));
}
void dynamicCases() {
    foreach(c;cases) {
        auto matrix=[c.a[0][0],c.a[0][1],c.a[1][0],c.a[1][1]];
        auto offset=c.u[].dup;
        auto first=DynamicAffineTransform("a","b",2,matrix,offset,0.25,0.125);
        DynamicAffineTransform inverse;
        assert(first.tryInverse(inverse));
        assert(inverse.sourceId=="b" && inverse.targetId=="a" && inverse.dimension==2);
        assert(inverse.cost==0.25 && inverse.uncertainty==0.125);
        foreach(r;0..2) {
            foreach(col;0..2) close(inverse.matrix[r*2+col],c.inverse[r][col]);
            close(inverse.offset[r],c.inv_off[r]);
        }
        auto point=DynamicCoordinate("b",c.ap[].dup);
        auto result=inverse.apply(point);
        assert(result.success && result.value.spaceId=="a");
        foreach(i;0..2) close(result.value.values[i],c.p[i]);
        assert(matrix==[c.a[0][0],c.a[0][1],c.a[1][0],c.a[1][1]] && offset==c.u[]);
        // inverse owns its numerical buffers and does not change the source.
        inverse.matrix[0]=10000; inverse.offset[0]=10000;
        assert(first.matrix[0]==c.a[0][0] && first.offset[0]==c.u[0]);
    }
    auto pivot=DynamicAffineTransform("a","b",2,[0.0,2,4,6],[3.0,-5],2.0,0.5);
    DynamicAffineTransform inverse;
    assert(pivot.tryInverse(inverse));
    assert(inverse.matrix==[-0.75,0.25,0.5,0]);
    assert(inverse.offset==[3.5,-1.5]);
    // Last-pivot singularity, zero matrix, invalid shape/identifier/dimension/cost.
    auto failures=[
        DynamicAffineTransform("a","b",2,[1.0,2,2,4],[1.0,2]),
        DynamicAffineTransform("a","b",2,[0.0,0,0,0],[1.0,2]),
        DynamicAffineTransform("a","b",2,[1.0,0,1],[1.0,2]),
        DynamicAffineTransform("a","b",2,[1.0,0,0,1],[1.0]),
        DynamicAffineTransform("","b",2,[1.0,0,0,1],[1.0,2]),
        DynamicAffineTransform("a","b",0,[],[]),
        DynamicAffineTransform("a","b",2,[1.0,0,0,1],[1.0,2],-1)];
    foreach(failure;failures) {
        inverse=pivot;
        assert(!failure.tryInverse(inverse));
        assertInit(inverse);
    }
    auto valid=DynamicAffineTransform("a","b",2,[1.0,0,0,1],[0.0,0]);
    auto wrongId=DynamicCoordinate("wrong",[1.0,2]);
    auto wrongSize=DynamicCoordinate("a",[1.0]);
    assert(valid.apply(wrongId).error==TransformError.invalidCoordinate);
    assert(valid.apply(wrongSize).error==TransformError.invalidCoordinate);
    assert(failures[2].apply(wrongSize).error==TransformError.invalidTransform);
}
}

version(Markers) {
struct Plain {}
struct MetadataOnly { alias SpaceType=A; alias ValueType=double; enum dimension=2; }
struct Partial { alias SpaceType=A; enum isCoordinateVectorType=true; }
struct FalseMarkers { alias SpaceType=A; alias ValueType=double; enum dimension=2;
    enum isCoordinateVectorType=false; enum isCoordinateBoundsType=false; }
alias V=CoordinateVector!(A,double);
alias Bounds=CoordinateBounds!(A,double);
static assert(isCoordinateVector!V && isCoordinateVector!(const(V)) && isCoordinateVector!(immutable(V)));
static assert(isCoordinateBounds!Bounds && isCoordinateBounds!(const(Bounds)));
static assert(!isCoordinateBounds!V && !isCoordinateVector!Bounds);
static assert(!isCoordinateVector!CA && !isCoordinateBounds!CA);
static assert(!isCoordinateVector!MetadataOnly && !isCoordinateBounds!MetadataOnly);
static assert(!isCoordinateVector!Plain && !isCoordinateBounds!Plain);
static assert(!isCoordinateVector!Partial && !isCoordinateBounds!Partial);
static assert(!isCoordinateVector!FalseMarkers && !isCoordinateBounds!FalseMarkers);
static assert(!isCoordinateVector!int && !isCoordinateBounds!int);
static assert(!isCoordinateVector!void && !isCoordinateBounds!void);
}

version(Pipeline) {
struct Allocating {
    mixin transformContract!(A,B,double,2);
    CB forward(CA p) const @safe pure nothrow {
        auto scratch=new double[2];
        scratch[]=p.values[];
        return CB([scratch[0]+3,scratch[1]-4]);
    }
}
struct Throwing {
    mixin transformContract!(A,B,double,2);
    CB forward(CA p) const @safe {
        if(p.values[0]<0) throw new Exception("review error");
        return CB(p.values);
    }
}
void affineAttributes() @safe pure nothrow @nogc {
    auto a=AB([[2,-1],[3,4]],[5,-2]);
    auto b=BC([[0,2],[-1,3]],[-7,6]);
    assert(compose(a,b).forward(CA([4,-3])).values==[-11,-16]);
}
void allocatingAttributes() @safe pure nothrow {
    auto b=BC([[1,0],[0,1]],[0,0]);
    assert(compose(Allocating(),b).forward(CA([4,-3])).values==[7,-7]);
}
static assert(!__traits(compiles, () @nogc {
    auto b=BC([[1,0],[0,1]],[0,0]);
    auto result=compose(Allocating(),b).forward(CA([4,-3]));
}));
static assert(!__traits(compiles, () nothrow {
    auto b=BC([[1,0],[0,1]],[0,0]);
    auto result=compose(Throwing(),b).forward(CA([4,-3]));
}));
static assert(!__traits(compiles, compose(AB.init,AB.init)));
static assert(!__traits(compiles, compose(AB.init,BC.init).forward(CB.init)));
void pipelineCases() {
    affineAttributes(); allocatingAttributes();
    auto b=BC([[1,0],[0,1]],[0,0]);
    bool caught;
    try { compose(Throwing(),b).forward(CA([-1,0])); }
    catch(Exception e) { caught=e.msg=="review error"; }
    assert(caught,"pipeline must propagate throwing step");
}
}
void main() {
    version(Affine) { affineCases!float(); affineCases!double(); affineCases!real(); writeln("PASS affine: 64 independent 2D oracles x float/double/real, identities/zero"); }
    version(Ctfe) writeln("PASS CTFE: fixed non-diagonal matrix, offset and forward values");
    version(Dynamic) { dynamicCases(); writeln("PASS dynamic inverse: 64 independent oracles + pivot + 7 failures; max scaled error=",maxScaledError," tolerance=1e-12"); }
    version(Markers) writeln("PASS markers: positive, qualified, wrong kind, missing and incomplete metadata");
    version(Pipeline) { pipelineCases(); writeln("PASS pipeline: affine @safe/pure/nothrow/@nogc; allocating and throwing steps; negative attributes/spaces"); }
}
