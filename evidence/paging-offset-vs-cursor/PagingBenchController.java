package ccommit.stylehub.product.controller;

import ccommit.stylehub.product.dto.response.ProductListResponse;
import ccommit.stylehub.product.entity.QProduct;
import ccommit.stylehub.user.entity.QUser;
import ccommit.stylehub.user.enums.StoreStatus;
import com.querydsl.core.types.Projections;
import com.querydsl.jpa.impl.JPAQueryFactory;
import lombok.RequiredArgsConstructor;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import java.util.List;

// 측정 전용 임시 엔드포인트. 커밋하지 않는다. ProductQueryRepository 와 같은 쿼리에서 커서 조건 대신 OFFSET 만 쓴다.
@RestController
@RequiredArgsConstructor
public class PagingBenchController {

    private final JPAQueryFactory queryFactory;

    @GetMapping("/products/bench-offset")
    @Transactional(readOnly = true)
    public List<ProductListResponse> offset(@RequestParam long offset, @RequestParam(defaultValue = "20") int size) {
        QProduct product = QProduct.product;
        QUser user = QUser.user;
        return queryFactory
                .select(Projections.constructor(ProductListResponse.class,
                        product.productId, user.userId, user.storeName, product.name,
                        product.mainCategory, product.subCategory, product.price, product.imageUrl))
                .from(product)
                .join(product.user, user)
                .where(user.storeStatus.eq(StoreStatus.APPROVED))
                .orderBy(product.productId.desc())
                .offset(offset)
                .limit(size + 1)
                .fetch();
    }
}
